#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/encodable_value.h>

#include <memory>
#include <string>

#include "win32_window.h"

// The name on the window, and the folder under the local application data that
// holds this app's settings on this computer.
#ifdef CALICO_NIGHTLY
#define APP_NAME L"calico nightly"
#define SETTINGS_FOLDER L"\\Kronoblok Nightly"
#else
#define APP_NAME L"calico"
#define SETTINGS_FOLDER L"\\Kronoblok"
#endif

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>> storage_channel_;

  // Shows a Windows notification. Clicking it brings the window forward and
  // leaves "kronoblok" for the app to pick up.
  bool Notify(const std::wstring& title, const std::wstring& body);
  void RemoveNotificationIcon();
  bool notification_icon_ = false;
  std::string launch_target_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
