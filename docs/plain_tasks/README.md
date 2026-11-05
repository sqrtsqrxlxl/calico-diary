# Plain Tasks

A minimalist Flutter app for Windows and Android, backed by one UTF-8 text file. No server, account, database, or runtime packages beyond Flutter. The app opens your file in place; Syncthing handles moving that file between devices.

## Run on Windows

Double-click `Start Plain Tasks.cmd`. The packaged Windows release is at `dist/Plain Tasks-0.2.1/plain_tasks.exe`, with a portable ZIP at `dist/PlainTasks-Windows.zip`. Keep the EXE together with its DLLs and `data` directory; copying the EXE alone will not work. A normal local rebuild outputs to `build/windows/x64/runner/Release/plain_tasks.exe`.

On first launch, the app shows an unsaved preview of `scratchpad.txt`. Choose **Open a text file** to open an existing synced file, or **Create a text file** to save a new one into your synced folder. Preview edits are temporary and are not transferred when opening another file. The app remembers the last selected file. A Windows command-line argument can also select a file:

```powershell
& '.\build\windows\x64\runner\Release\plain_tasks.exe' 'D:\Sync\todo list.txt'
```

## What works

- My Day, Upcoming, Completed and Everything views; separate lists; search. My Day keeps completed tasks crossed out in place and shows upcoming tasks compactly beneath their parents. Completing a task plays a brief expanding sweep and unlocks its children; reduced-motion settings disable the sweep.
- Compact Markdown-style title / H1 / H2 / H3 hierarchy in file order. All headings use the same sans-serif font and dark colour, with size and weight distinguishing the levels. Stars are gold. The top bar follows the list you scroll into; the bundled first list is named **My Day**. Roots in the sidebar represent separate lists.
- Click a title or heading to collapse/expand its contents. Nested folds are retained while using the app, including file reloads and view changes. Search temporarily reveals matches; clearing it restores your folds. Folding does not change the text file.
- Dependent tasks unlock when their parent is completed, including cross-list links.
- Add and edit tasks with title, calendar/time pickers for due and optional reminder times, and star controls. Form edits preserve unknown metadata and dependencies; renaming a parent updates its resolved explicit links.
- Navigate a folder-style category tree in **Your lists**; use its plus buttons to create sections and subheadings. The folder-plus button creates a new list. Add Task uses a tree picker with the same creation controls; categories created there are saved together with the new task. Existing tasks keep their category when edited.
- Edit the whole file using **Edit file**, and undo the latest app edit.
- Open/create a local file, remember it across launches, reload every three seconds and on resume.
- Refuse stale edits if the file has changed; keep the most recent pre-edit text in a local recovery file.
- Desktop and phone layouts with lazily laid out task rows.

See [SYNTAX.md](SYNTAX.md) for the precise interpretation of your scratch-pad syntax.

## Syncthing setup

1. Put `todo list.txt` in a folder that Syncthing syncs between Windows and Android.
2. Open that device's local copy in Plain Tasks on each device.
3. Let Syncthing finish syncing before switching devices to edit.

Only the text file is authoritative. Do not sync the app settings or build directory. Syncthing is external to the app; the app does not claim that a save has reached another device. Enable Syncthing file versioning if you want historical recovery. Resolve any `sync-conflict` copies manually; this app does not merge simultaneous offline edits.

Windows saves a flushed temporary sibling file and renames it over the original. The temporary file ends in `.tmp`; you can exclude `*.plaintasks-*.tmp` in Syncthing. Android writes through the system document provider; atomic replacement is not guaranteed. Both platforms compare the current source before writing, but a change in the tiny interval between comparison and replacement is still possible. This is a single-user file workflow, not a transactional multi-writer database.

Settings and a single pre-edit `recovery.txt` live outside the synced folder: `%APPDATA%\Plain Tasks` on Windows and private app storage on Android. There is no duplicate task database. Reopening a missing or moved file requires choosing it again. The previous file is not silently recreated.

## Android

The native Android implementation uses `ACTION_OPEN_DOCUMENT` with persisted read/write permission, so it edits the selected shared document rather than an imported copy. Choose the actual local file in your synced folder, not a cloud provider's separate copy. Replacing a document via sync can invalidate some providers' saved URI; reopen it if the app reports access failure.

After installing the APK, add **Plain Tasks** from your app drawer to your home screen. This release provides a normal app icon, not a live home-screen task widget.

**Android build status:** source is included, but this development machine did not have an Android SDK when the project was created. The Android platform channel has not yet been built or tested on a device. Install/configure the Android SDK and accept its licenses, then:

```powershell
flutter doctor
flutter pub get
flutter build apk --debug
```

The debug APK will be at `build/app/outputs/flutter-apk/app-debug.apk`. The generated release Gradle configuration currently uses a debug signing key; configure your own signing key before distribution.

## Development and validation

```powershell
flutter pub get
flutter run -d windows
flutter analyze
flutter test
flutter build windows --release
```

Flutter 3.44.2 / Dart 3.12.2 were used. Tests cover the original scratch pad, dependency activation, circular and ambiguous links, lossless checkbox changes, stale writes, undo, task creation, and desktop/mobile layouts. A 10,001-task linked chain parsed in approximately 77 ms in a local test; actual devices and UI workloads vary. Parsing, indexed parent resolution, and cycle detection are linear in the input size. The entire file is read/written per save, which is appropriate for a personal list.

**Current limits:** reminder metadata does not trigger notifications; there are no recurring tasks, automatic conflict merging, stable task IDs, or home-screen widgets. Edit advanced metadata/dependency syntax through the source editor. Due dates without timezone offsets use each device's local timezone.

References: [Flutter Android setup](https://docs.flutter.dev/platform-integration/android/setup), [Android shared-document access](https://developer.android.com/training/data-storage/shared/documents-files).
