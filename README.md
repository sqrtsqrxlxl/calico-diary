# My Apps

One Flutter project and one Android/Windows application containing **Kronoblok**, **Plain Tasks**, and **Media Log**. The home screen is an application picker; the grid button inside each app returns to that menu.

The canonical project is this repository. Plain Tasks source, tests, and syntax documentation were consolidated from the neighbouring `35.08 Todo List` project into `lib/apps/plain_tasks/`, `test/plain_tasks/`, and `docs/plain_tasks/`. The original folder is retained as a source backup; it is not a runtime dependency.

## Data files

Choose **Data folder** and select your existing `My App Data` folder. The app reads its structure, including nested subfolders, and discovers existing app data. You may also choose an individual app's folder. Existing recognized files are opened where they are; the app does not create another `My App Data` wrapper or mount a drive.

For a new, empty folder, opening each app creates:

```text
My App Data/
  Kronoblok/
    kronoblok.json
  Plain Tasks/
    tasks.txt
  Media Log/
    media-log.json
```

- **Kronoblok:** one readable UTF-8 JSON file containing tags and half-hour records. It has `schema: 1`, `app: kronoblok`, a revision, a logical clock, `tags`, and `slots`. A slot key such as `2026-11-05/18` means 09:00–09:30. The complete current state is stored in this file; no new event files are created.
- **Plain Tasks:** one UTF-8 text file in the original task syntax. Existing task text, headings, metadata, and dependencies are retained. See [task syntax](docs/plain_tasks/SYNTAX.md).

If several databases for the same app are found, opening that app asks which file to use. The folder browser shows the selected folder's real contents. Other app folders are left untouched.

The selected files are authoritative. The app keeps only the open document in memory. It writes edits back to the selected file and remembers the folder and relative filenames in private `workspace.json` settings. There is no private database mirror, connected-folder state, or disconnect action. If the folder is unavailable, saving fails visibly; it never silently saves somewhere else. Missing or corrupt files are preserved rather than reset.

## Syncthing

Pair the `My App Data` folders on your devices in Syncthing, then select each device's local folder in My Apps. Syncthing transfers the ordinary JSON and text files. The app rereads the active files periodically and when resumed.

Let Syncthing finish before switching devices to edit. These are whole-file documents: simultaneous offline edits can produce a Syncthing conflict file, which needs manual resolution. The app refuses stale writes it can detect; it does not claim to merge simultaneous offline databases. Enable Syncthing versioning for history if desired. Do not sync the private device settings, signing keys, or build folders.

Windows writes a flushed temporary sibling file, checks the previous contents again, and replaces the original. Android accesses the selected folder through its system document provider and resolves the relative filename on each read/write. It uses a temporary sibling and a recoverable rename sequence; provider replacement is not a cross-device transaction. Permission to the selected Android folder persists across restarts. No broad storage permission or virtual filesystem is used.

## Upgrade from the separate apps

The Android package ID and release signing key are unchanged from Kronoblok 1.0.0. Installing My Apps 2.0.0 over that APK retains the old app data. Keep the old data until you have checked the migration.

When there is no existing Kronoblok JSON file in the chosen folder, the app converts the previous private event journal and recognized legacy `events` folders into the new single JSON file. Conversion preserves tag edits and activity records. Original event files are left untouched as migration backups and receive no further writes. If a JSON database already exists, that database takes precedence: old private records are not mixed into it.

Plain Tasks discovers existing text files in the chosen folder. On Windows, if a new tasks file is needed, it first checks the old Plain Tasks file setting; otherwise it uses the original scratchpad bundled with that project. On Android, select the folder containing the old tasks file, since another Android application's private settings cannot be read directly.

## Apps

Kronoblok retains its 24-row/two-column timeline, tag painting, range selection, undo, week view, starter sets, 48 color swatches, HSL picker, and hex color entry. Night hours are dimmed from 18:00 to 06:00. Phone timeline rows are at least 40 logical pixels tall and scroll vertically. The Windows app opens in a phone-shaped portrait window by default; resize or maximize it for the desktop layout.

Choose a tag, then drag from one half-hour block to another to paint the inclusive time range. The range previews while dragging and saves on release; one Undo reverses the whole stroke. Eraser works the same way. Hold near the top or bottom of the timeline to scroll while painting. To scroll without painting, drag the hour labels or use the hand button; choosing a tag returns to painting. Swipe the date bar or use its arrows to change days.

Plain Tasks retains task lists, nested categories, dependencies, My Day/Upcoming/Completed/Everything, search, stars, due/reminder fields, source editing, folding, and undo. Reminder fields are metadata; they do not schedule notifications.

## Media Log data and compatibility

Media Log is a text-only collection for books, films, anime, plays, musicals, stage shows, and TV drama, with editable tags. Entries have a title, optional description, one tag, status, and optional 0–5 rating in increments of 0.5. Unrated and zero are distinct. Status sections are Wish list, In progress, Finished, On hold, and Dropped. Use the grouping button for tag sections, or the filter button to show one tag.

`Media Log/media-log.json` is the only authoritative Media Log database, discovered and saved through the same chosen-folder system as the other apps. Its data schema is independent of the APK version. Schema 1 stores `app: media_log`, a revision, `tags`, and `entries`. Entries and tags have stable IDs: editing titles, renaming tags, archiving tags, and app updates do not replace those IDs. Tag archiving retains existing entry links. Entry timestamps are UTC ISO-8601 strings; status IDs are `planned`, `in_progress`, `finished`, `on_hold`, and `dropped`. Ratings are null or numbers from 0 through 5 at half-point increments.

The reader/writer preserves unknown fields at database, entry, and tag level, so future metadata or import identifiers can be added without losing them on a subsequent edit. Unsupported schema versions are refused without rewriting the file. Future breaking format changes must use an explicit migration rather than reset user data. Undo reverses the most recent saved change in the current session; external reload clears undo to avoid replacing another device's changes.

Website imports and MyAnimeList/Bangumi integration are deliberately deferred. No website access, thumbnail download, API client, account connection, or import UI is implemented.

## Development

Flutter 3.44.2 / Dart 3.12.2, with Android API 36, minimum API 24, Java 17, NDK 28.2.13676358, and CMake 3.22.1. There are no third-party Dart runtime plugins.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build windows --release
./tools/build_release.ps1 -AndroidSdk <your-android-sdk>
```

Windows builds `build/windows/x64/runner/Release/my_apps.exe`. Keep it with its DLLs and runtime `data` directory. That runtime directory contains Flutter assets; it is unrelated to the folder you select for your personal data.

Release APKs and AABs are versioned under `dist/<version>/`, with SHA-256 checksums. Install the APK on your phone; AAB is the store-distribution bundle. The persistent release key and credentials remain in ignored `.signing/kronoblok-release.jks` and `android/key.properties`. Back up both privately and reuse them for updates. Do not regenerate the key.

`tools/check_android_native.ps1` independently compiles the Android folder bridge against the installed Flutter embedding. `tools/make_icons.py` regenerates geometric launcher icons using Pillow.
