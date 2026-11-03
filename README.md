# Kronoblok

A local-first Flutter activity journal for Android and Windows. Every day has 48 half-hour blocks. No account, server, analytics, onboarding copy, or fabricated activity history.

## Use

- Choose a tag in the right-hand palette, then tap blocks to paint them. Tap a block without an active brush to open its tag picker.
- Long-press a block, or use **Select**, to select several blocks. Select two endpoints and choose **Range** to include the blocks between them. Choose a tag to fill the selection.
- Use the eraser to clear blocks. **Undo** (or Ctrl+Z on Windows) reverses the last local block edit. Undo history lasts for the current session.
- The day timeline has 24 hourly rows, two half-hour cells per row, and hour labels in the left margin. Hours 18–23 and 0–5 are subtly dimmed. Tap the date heading to expand or collapse the calendar; use the arrows or swipe horizontally to change days. **Week** shows a seven-day overview; tap a week column to open that day.
- **Tags** manages names, 48 preset swatches, a draggable HSL saturation/lightness panel with a hue slider, and custom six-digit hex colors. Archive a tag to remove it from the palette while preserving its history; archived tags can be restored.
- **Everyday** is included initially. **Focus** is an optional second starter set. Applying a starter set only adds missing tags; it does not reset colors, rename existing tags, or populate time blocks.

## Sync with Syncthing

1. Create a dedicated folder such as `Documents/Kronoblok` on each device and pair those folders in Syncthing using send-and-receive mode.
2. In Kronoblok, open the folder icon and choose that same local folder on each device. Android uses the system folder picker and retains permission across restarts. Choose a normal shared-storage subfolder, rather than Android/data or the storage root.
3. Keep the complete `events` subfolder synced. The app refreshes the folder every 15 seconds while open, when resumed, and after local edits. **Refresh** also imports changes immediately.

Kronoblok does not run or configure Syncthing. The app saves edits locally first, then mirrors them to the selected folder. If that folder is unavailable, logging continues on the device and pending edits are copied when access returns. Disconnecting or changing folders keeps the local journal. Connecting a different folder merges its history with the local journal.

Different blocks merge independently. For conflicting changes to the same block or tag, the later logical timestamp wins; the event ID breaks equal-time ties. Keep device clocks reasonably aligned. Clear operations are retained, so an old device cannot resurrect a block merely by syncing an earlier file.

The local data directory is shown in **Data folder**. On Windows it defaults to `%LOCALAPPDATA%/Kronoblok/data`. Android's private copy is inside the app's files directory; the user-selected shared folder is the portable copy. Before uninstalling, make sure the shared folder has received all edits. Uninstalling removes Android's private copy.

## Data format

```text
<selected folder>/
  events/
    evt-<32-character event ID>.json
    ...
```

Each UTF-8 JSON file is an immutable transaction with `schema: 1`, a random event `id`, a logical microsecond `clock`, and `changes`. Slot keys are local calendar dates plus an index, e.g. `2026-11-03/18` means 09:00–09:30. Each slot holds one tag ID or `null` (clear). Tag records contain their ID, name, ARGB color, and archived status. Timezones do not shift recorded calendar blocks. All days intentionally contain 48 wall-clock slots, including daylight-saving transitions.

Events are published via temporary files and rename. Partial files and Syncthing metadata are ignored. Malformed or unsupported event files are preserved and reported; they are not silently overwritten. Do not edit or delete individual event files, enable Syncthing ignore-delete behavior, or sync the app's private settings. Back up the entire selected folder. Version 1.0 retains the complete event history and does not compact it.

## Development

Flutter stable 3.44.2 / Dart 3.12.2 were used. There are no third-party runtime Dart plugins. The native bridges only provide the application data path and folder access: Android uses the Storage Access Framework; Windows uses the system folder dialog. Android targets API 36, minimum API 24, with Java 17.

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d windows
flutter build windows --release
```

The desktop executable is `build/windows/x64/runner/Release/kronoblok.exe`. Keep the DLLs and `data` directory beside it when copying the application; `data` beside the executable contains Flutter runtime assets, while the activity journal is stored at the separate location above.

The native Android bridge can be compiled independently before APK packaging:

```powershell
./tools/check_android_native.ps1
```

That script downloads pinned Android API reference libraries and the Kotlin compiler into ignored `.tooling/`, then checks the native source against the installed Flutter embedding. This is a source compilation check, not a full Android Gradle build or device test.

## Signed Android releases

The app is versioned in `pubspec.yaml`. Release builds use a persistent RSA signing key, rather than the debug certificate. The key is stored privately in `.signing/kronoblok-release.jks`, with credentials in `android/key.properties`; both are ignored by Git. Back up both privately and reuse them for every update. The build does not fall back to a debug key.

Install Android SDK Platform 36, Build Tools 36.0.0, platform-tools, and NDK 28.2.13676358. Java 17 is required. Then run:

```powershell
# First-time signing setup only; never replace an existing release key.
./tools/create_signing_key.ps1
./tools/build_release.ps1 -AndroidSdk <your-android-sdk-path>
```

The release script runs analysis and tests, builds a signed release APK and Android App Bundle, verifies signing and alignment, and writes versioned artifacts with SHA-256 checksums to `dist/<version>/`. The `.apk` is the file to install on your phone; the `.aab` is for distribution through an app store. With USB debugging enabled and the phone authorized, install using `adb install -r <apk-path>`. The first release still needs a real-phone smoke test for the Android folder picker and Syncthing folder access.

Launcher icons can be regenerated with `python tools/make_icons.py` (requires Pillow). The Android folder permission and provider-specific atomic rename behavior still require a phone or emulator smoke test.

References: [Flutter Android deployment](https://docs.flutter.dev/deployment/android), [Android shared document storage](https://developer.android.com/training/data-storage/shared/documents-files), [Kotlin compiler options](https://kotlinlang.org/docs/compiler-reference.html).
