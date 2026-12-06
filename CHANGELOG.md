# Changelog

## Unreleased

- Kronoblok 1.0.0 `events/evt-*.json` files are deleted after they are imported, once the new files are verified to contain them. Event folders beside an existing database are left untouched.

- Plain Tasks: an edit made while the three-second background reload was reading the file is no longer dropped; it waits for the reload instead.
- Plain Tasks: new tasks are inserted before a closing `</Todo-List>` marker rather than after it.
- Opening an app no longer rereads every Kronoblok monthly file while scanning the data folder.
- Windows: the start-up window is kept inside the screen's work area on small or display-scaled monitors.


## 2.2.1 — 2026-11-08

- Removed Kronoblok drag painting and its hand/brush toggle; the timeline scrolls normally while tags or Eraser are selected.
- Removed swipe date navigation. Use the previous/next buttons or the date calendar.
- Retained tap editing, long-press selection, range selection, erasing, and Undo.

## 2.2.0 — 2026-11-05

- Renamed the suite to Toolbox and Media Log to MochaList, preserving existing data locations, stable IDs, Android package ID, and signing key.
- Kronoblok now stores tags in schema 2 settings and activity in separate monthly JSON files; edits write only the affected month.
- Automatic migration of schema 1 history, with a preserved original backup and resumable interrupted migration.
- Consolidated the project as 35.09 Toolbox and archived the original Plain Tasks source before removing its separate folder.
- Drag across Kronoblok half-hour cells to paint or erase a time range, with a live preview and one undo step per stroke.
- Hold a painting stroke near the timeline edges to scroll through the day.
- Scroll using the hour gutter or hand tool, and swipe the date bar to change days without painting.
- Cancelled gestures and failed saves leave the existing data intact.

## 2.1.0 — 2026-11-05

- Added Media Log as the third application in My Apps.
- Text-only entries with title, description, editable media tags, five status sections, and optional half-point ratings from 0 to 5.
- Search, tag filtering, grouping by tag or status, editing, deletion, and undo.
- One authoritative media-log.json file in the selected data folder, with stable IDs, schema versioning, and preservation of unknown extension fields.
- MyAnimeList/Bangumi and other website imports remain deferred.

## 2.0.1 — 2026-11-05

- Increased phone timeline rows to at least 40 logical pixels for larger half-hour cells.
- Open the Windows preview in a phone-shaped portrait window by default; resizing still enables the desktop layout.

## 2.0.0 — 2026-11-05

- Combined Kronoblok and Plain Tasks in one My Apps launcher and Flutter project.
- Added a shared data-folder browser that discovers app files in existing subfolders.
- Replaced Kronoblok's private/mirrored event stores with one authoritative JSON file in the selected folder.
- Plain Tasks opens its existing text file in place, retaining task syntax, hierarchy, dependencies, search, and editing.
- Existing Kronoblok events can be converted once to JSON; originals are preserved and existing JSON databases take precedence.
- Missing, changed, or inaccessible files raise an error instead of silently using a private copy or recreating deleted data.
- Retained the Android package ID and release key so this APK updates Kronoblok 1.0.0 in place.

## 1.0.0 — 2026-11-03

- Android and Windows activity journal with 48 half-hour blocks per day.
- Two-column daily timeline, hour labels, night shading, collapsible calendar, and swipe navigation.
- Paint with tags, select ranges, erase, and undo block edits.
- Custom tags, 48 color presets, a visual HSL picker, and hex color entry.
- Weekly overview and Everyday/Focus starter sets.
- Local-first immutable JSON journal with selectable Syncthing folders and deterministic merging.
- Persistent Android folder permissions and a dedicated release signing key.
