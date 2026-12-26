#include "flutter_window.h"

#include <optional>
#include <shellapi.h>
#include <shlobj.h>
#include <shobjidl.h>
#include <flutter/standard_method_codec.h>

#include "resource.h"
#include "utils.h"

#include "flutter/generated_plugin_registrant.h"

namespace {
constexpr UINT kNotificationMessage = WM_APP + 41;
constexpr UINT kNotificationId = 1;

std::wstring Utf16(const std::string& text) {
  int length = ::MultiByteToWideChar(CP_UTF8, 0, text.data(),
                                     static_cast<int>(text.size()), nullptr, 0);
  std::wstring result(length, L'\0');
  ::MultiByteToWideChar(CP_UTF8, 0, text.data(), static_cast<int>(text.size()),
                        result.data(), length);
  return result;
}

std::string StringArgument(const flutter::EncodableValue* arguments,
                           const char* name) {
  const auto* map = std::get_if<flutter::EncodableMap>(arguments);
  if (!map) return "";
  auto found = map->find(flutter::EncodableValue(name));
  if (found == map->end()) return "";
  const auto* text = std::get_if<std::string>(&found->second);
  return text ? *text : "";
}
}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  RegisterPlugins(flutter_controller_->engine());
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  storage_channel_ = std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
      flutter_controller_->engine()->messenger(), "app.kronoblok/storage",
      &flutter::StandardMethodCodec::GetInstance());
  storage_channel_->SetMethodCallHandler([this](const auto& call, auto result) {
    if (call.method_name() == "supportDirectory") {
      PWSTR path = nullptr;
      HRESULT hr = SHGetKnownFolderPath(FOLDERID_LocalAppData, 0, nullptr, &path);
      if (FAILED(hr)) {
        result->Error("storage", "Cannot locate application data");
        return;
      }
      std::wstring directory(path);
      CoTaskMemFree(path);
      directory += L"\\Kronoblok";
      result->Success(flutter::EncodableValue(Utf8FromUtf16(directory.c_str())));
    } else if (call.method_name() == "pickFolder" ||
               call.method_name() == "pickImage") {
      const bool folder = call.method_name() == "pickFolder";
      IFileOpenDialog* dialog = nullptr;
      HRESULT hr = CoCreateInstance(CLSID_FileOpenDialog, nullptr, CLSCTX_INPROC_SERVER,
                                   IID_PPV_ARGS(&dialog));
      if (FAILED(hr)) {
        result->Error("picker", "Cannot open the picker");
        return;
      }
      DWORD options = 0;
      dialog->GetOptions(&options);
      if (folder) {
        dialog->SetOptions(options | FOS_PICKFOLDERS | FOS_FORCEFILESYSTEM | FOS_PATHMUSTEXIST);
        dialog->SetTitle(L"My App Data folder");
        dialog->SetOkButtonLabel(L"Use folder");
      } else {
        const COMDLG_FILTERSPEC pictures[] = {
            {L"Pictures", L"*.jpg;*.jpeg;*.png;*.webp;*.gif;*.bmp"}};
        dialog->SetFileTypes(1, pictures);
        dialog->SetOptions(options | FOS_FORCEFILESYSTEM | FOS_FILEMUSTEXIST);
        dialog->SetTitle(L"Choose a picture");
        dialog->SetOkButtonLabel(L"Use picture");
      }
      hr = dialog->Show(GetHandle());
      if (hr == HRESULT_FROM_WIN32(ERROR_CANCELLED)) {
        result->Success();
      } else if (FAILED(hr)) {
        result->Error("picker", "Nothing could be selected");
      } else {
        IShellItem* item = nullptr;
        hr = dialog->GetResult(&item);
        PWSTR path = nullptr;
        if (SUCCEEDED(hr)) hr = item->GetDisplayName(SIGDN_FILESYSPATH, &path);
        if (SUCCEEDED(hr)) {
          result->Success(flutter::EncodableValue(Utf8FromUtf16(path)));
          CoTaskMemFree(path);
        } else {
          result->Error("picker", folder ? "Cannot access the selected folder"
                                         : "Cannot open the selected picture");
        }
        if (item) item->Release();
      }
      dialog->Release();
    } else if (call.method_name() == "notify") {
      if (Notify(Utf16(StringArgument(call.arguments(), "title")),
                 Utf16(StringArgument(call.arguments(), "body")))) {
        result->Success();
      } else {
        result->Error("notify", "Windows did not show the notification");
      }
    } else if (call.method_name() == "takeLaunchTarget") {
      if (launch_target_.empty()) {
        result->Success();
      } else {
        result->Success(flutter::EncodableValue(launch_target_));
        launch_target_.clear();
      }
    } else {
      result->NotImplemented();
    }
  });

  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

bool FlutterWindow::Notify(const std::wstring& title, const std::wstring& body) {
  RemoveNotificationIcon();
  NOTIFYICONDATAW data = {};
  data.cbSize = sizeof(data);
  data.hWnd = GetHandle();
  data.uID = kNotificationId;
  data.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP | NIF_INFO;
  data.uCallbackMessage = kNotificationMessage;
  data.hIcon = ::LoadIcon(::GetModuleHandle(nullptr), MAKEINTRESOURCE(IDI_APP_ICON));
  data.dwInfoFlags = NIIF_USER;
  wcsncpy_s(data.szTip, L"calico", _TRUNCATE);
  wcsncpy_s(data.szInfoTitle, title.c_str(), _TRUNCATE);
  wcsncpy_s(data.szInfo, body.c_str(), _TRUNCATE);
  notification_icon_ = ::Shell_NotifyIconW(NIM_ADD, &data) != FALSE;
  return notification_icon_;
}

void FlutterWindow::RemoveNotificationIcon() {
  if (!notification_icon_) return;
  NOTIFYICONDATAW data = {};
  data.cbSize = sizeof(data);
  data.hWnd = GetHandle();
  data.uID = kNotificationId;
  ::Shell_NotifyIconW(NIM_DELETE, &data);
  notification_icon_ = false;
}

void FlutterWindow::OnDestroy() {
  RemoveNotificationIcon();
  storage_channel_ = nullptr;
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case kNotificationMessage:
      if (LOWORD(lparam) == NIN_BALLOONUSERCLICK || LOWORD(lparam) == WM_LBUTTONUP) {
        launch_target_ = "kronoblok";
        if (::IsIconic(hwnd)) ::ShowWindow(hwnd, SW_RESTORE);
        ::SetForegroundWindow(hwnd);
        RemoveNotificationIcon();
      } else if (LOWORD(lparam) == NIN_BALLOONTIMEOUT) {
        RemoveNotificationIcon();
      }
      return 0;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
