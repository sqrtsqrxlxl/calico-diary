# calico

> **Honesty note:** this whole project is vibecoded. Every line of code, test and doc here was written by Claude (Anthropic's AI) through Claude Code, steered by me in plain language. I describe what I want and check the result; I haven't written the code by hand.

calico is a small personal app for Android and Windows that keeps three everyday tools in one place:

- **Kronoblok:** paint your day in half-hour blocks to see where your time actually went.
- **Plain Tasks:** a to-do list that lives in an ordinary text file. You get lists and folders (My Day first), due dates, reminders, stars and "later" tasks, and you can still open and edit the file by hand in any text editor.
- **MochaList:** a log of the books, anime, films and shows you're on or want to get to, with ratings.

Everything is saved as plain files in a folder you choose, never in a hidden database, so you can back them up or sync them between devices yourself (Syncthing works well). There's also an Android home-screen widget for ticking off and adding tasks, or glancing at what you're reading and watching. The look can be switched between several colour themes; Lavender Haze is the default.

It's built with Flutter and made for my own use, so expect rough edges. It's still in development: public versions start at 0.2.5 (internally this was Toolbox 2.5.0, earlier builds went by Toolbox and Kronoblok).

## Technical notes

One Flutter project builds one Android/Windows application containing all three apps. The home screen is an application picker; the grid button inside each app returns to that menu. Plain Tasks lives in `lib/apps/plain_tasks/`, `test/plain_tasks/` and `docs/plain_tasks/`.

## Data files

Choose **Data folder** and select your existing `My App Data` folder. The app reads its structure, including nested subfolders, and discovers existing app data. You may also choose an individual app's folder. Existing recognized files are opened where they are; the app does not create another `My App Data` wrapper or mount a drive.

For a new, empty folder, opening each app creates:

```text
My App Data/
  Kronoblok/
    kronoblok.json
    kronoblok.months/
      2026-11.json
  Plain Tasks/
    tasks.txt
  MochaList/
    mochalist.json
```

- **Kronoblok:** `kronoblok.json` contains tags and settings (`schema: 2`, `app: kronoblok`, `storage: monthly`). Its sibling `kronoblok.months/` folder contains `YYYY-MM.json` activity files (`schema: 1`, `app: kronoblok_month`). A slot key such as `2026-11-05/18` means 09:00–09:30. Painting or erasing writes only the affected month; tag changes write only settings. Empty months are retained after erasing. A custom settings filename such as `personal.json` uses `personal.months/` beside it.
- **MochaList:** one JSON collection file; older `Media Log/media-log.json` files remain discoverable and are opened in place.
- **Plain Tasks:** one UTF-8 text file in the original task syntax. Existing task text, headings, metadata, and dependencies are retained. See [task syntax](docs/plain_tasks/SYNTAX.md).

If several databases for the same app are found, opening that app asks which file to use. The folder browser shows the selected folder's real contents. Other app folders are left untouched.

The selected files are authoritative. The app keeps only the open document in memory. It writes edits back to the selected file and remembers the folder and relative filenames in private `workspace.json` settings. There is no private database mirror, connected-folder state, or disconnect action. If the folder is unavailable, saving fails visibly; it never silently saves somewhere else. Missing or corrupt files are preserved rather than reset.

## Syncthing

Pair the `My App Data` folders on your devices in Syncthing, then select each device's local folder in calico. Syncthing transfers the ordinary JSON and text files. The app rereads the active files periodically and when resumed.

Let Syncthing finish before switching devices to edit. Each month is an independent document, so edits to different months do not rewrite the same activity file. Concurrent edits to the same month, tag settings, MochaList file, or tasks file can still produce a Syncthing conflict file requiring manual resolution. The app refuses stale writes it can detect; it does not merge simultaneous offline edits. Sync the entire app folder, including settings and all monthly files. Known monthly files disappearing during an open session produce an error; a month absent when first opening a folder is treated as untracked history, so let Syncthing finish before opening the app. Enable Syncthing versioning for history if desired. Do not sync the private device settings, signing keys, or build folders.

Windows writes a flushed temporary sibling file, checks the previous contents again, and replaces the original. Android accesses the selected folder through its system document provider and resolves the relative filename on each read/write. It uses a temporary sibling and a recoverable rename sequence; provider replacement is not a cross-device transaction. Permission to the selected Android folder persists across restarts. No broad storage permission or virtual filesystem is used.

## Upgrade from the separate apps

The Android package ID and release signing key are unchanged from Kronoblok 1.0.0. Installing a calico (or older Toolbox 2.x) APK over it retains the old app data. Keep the old data until you have checked the migration.

Opening an existing schema 1 Kronoblok JSON file splits its activity into monthly files and preserves its original contents as `kronoblok.json.v1-<revision>.bak`. The monthly files are written before the settings file switches to schema 2. An interrupted migration can resume; differing existing monthly files are refused rather than overwritten. Older APKs cannot read schema 2, so update both devices before continuing to edit.

When no settings file exists, recognized legacy event journals (Kronoblok 1.0.0 `events/evt-*.json` files, in the data folder or the app's private storage) migrate directly into monthly storage. Once the new files are saved and contain every imported tag and slot, the imported event files are deleted, along with their `events` folder if nothing else is left in it. Other files in that folder are kept. An existing settings file always takes precedence: events are then neither imported nor deleted, so an `events` folder left over from an earlier upgrade stays until you remove it yourself.

Plain Tasks discovers existing text files in the chosen folder. On Windows, if a new tasks file is needed, it first checks the old Plain Tasks file setting; otherwise it uses the original scratchpad bundled with that project. On Android, select the folder containing the old tasks file, since another Android application's private settings cannot be read directly.

## Apps

Kronoblok retains its 24-row/two-column timeline, tag painting, range selection, undo, week view, starter sets, 48 color swatches, HSL picker, and hex color entry. Night hours are dimmed from 18:00 to 06:00. Phone timeline rows are at least 40 logical pixels tall and scroll vertically. The Windows app opens in a phone-shaped portrait window by default, shrunk if needed to fit the screen; resize or maximize it for the desktop layout.

Choose a tag, then tap individual half-hour blocks to paint them. Eraser also works by tapping. For a range, use Select, tap its endpoints, tap Range, then choose a tag or Eraser. Dragging the timeline scrolls without editing activity. Change dates with the previous/next buttons or tap the date to open its calendar; swiping does not change dates.

Kronoblok can remind you to fill in what you have been doing. Tap the settings button (sliders icon) at the top of Kronoblok, turn on Reminders, and pick 1, 4, 6 or 12 hours, or drag the slider to anything from 30 minutes to 24 hours. Tapping the notification opens Kronoblok. The setting belongs to the device and is not in the data folder. On Android it works with the app closed and is set again after a restart; it uses an inexact alarm, so it can come somewhat late. On Windows reminders only come while calico is open or minimised.

Plain Tasks retains task lists, nested categories, dependencies, My Day/Upcoming/Completed/Everything, search, stars, due/reminder fields, source editing, folding, and undo. Reminder fields are metadata; they do not schedule notifications (only Kronoblok has those).

## MochaList data and compatibility

MochaList is a text-only collection for books, films, anime, plays, musicals, stage shows, and TV drama, with editable tags. Entries have a title, optional description, one tag, status, and optional 0–5 rating in increments of 0.5. Unrated and zero are distinct. Status sections are Wish list, In progress, Finished, On hold, and Dropped. Use the grouping button for tag sections, or the filter button to show one tag.

For a new collection, `MochaList/mochalist.json` is the authoritative MochaList database. Existing Media Log files keep their original paths and `app: media_log` identity. Both are discovered and saved through the same chosen-folder system as the other apps. Its data schema is independent of the APK version. Schema 1 stores `app: media_log`, a revision, `tags`, and `entries`. Entries and tags have stable IDs: editing titles, renaming tags, archiving tags, and app updates do not replace those IDs. Tag archiving retains existing entry links. Entry timestamps are UTC ISO-8601 strings; status IDs are `planned`, `in_progress`, `finished`, `on_hold`, and `dropped`. Ratings are null or numbers from 0 through 5 at half-point increments.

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

Windows builds `build/windows/x64/runner/Release/calico.exe`. Keep it with its DLLs and runtime `data` directory. That runtime directory contains Flutter assets; it is unrelated to the folder you select for your personal data.

Release APKs and AABs are versioned under `dist/<version>/`, with SHA-256 checksums. Install the APK on your phone; AAB is the store-distribution bundle. The persistent release key and credentials remain in ignored `.signing/kronoblok-release.jks` and `android/key.properties`. Back up both privately and reuse them for updates. Do not regenerate the key.

`tools/check_android_native.ps1` independently compiles the Android folder bridge against the installed Flutter embedding. `tools/make_icons.py` regenerates geometric launcher icons using Pillow.
