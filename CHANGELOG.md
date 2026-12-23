# Changelog

## 0.2.5 (indev, internally 2.5.0)

- Renamed the app and project to **calico**. The icon, Android package ID, signing key and settings locations are unchanged, so it installs over Toolbox and keeps your data. Version numbers restart at 0.2.5 while it is in development.
- Plain Tasks: **rename or delete** any list or folder from the ⋮ button beside it in the sidebar. Deleting a folder can keep its tasks in the folder around it; Undo brings everything back.
- Plain Tasks: the task editor's folder button now **moves the task** to another folder, not only new tasks.
- Plain Tasks: **New folder** (while moving tasks) can go inside any list or folder, and shows where it will land before you create it. "Sections" are called folders throughout.
- Plain Tasks: a list called **My Day** always shows first, wherever it sits in the file; new tasks default to the list at the top.
- Home-screen widget: Plain Tasks shows **one list or folder at a time** (My Day by default). Tap its name to switch to another list or a folder inside one.
- Home-screen widget: a **+ button** next to Home adds a task to the list or folder on show, without opening the app.
- Home-screen widget: MochaList rows have a clearer hierarchy (big group headings, bold titles, small type labels) and **five stars on the right**, filled to the rating.
- Plain Tasks: **long-press a task to select it**, tap more to add them, then move them all to another folder, tick them off or delete them in one go (one Undo puts it all back). The move sheet can make a **new folder** on the spot, inside a list or as a new list. Subtasks move with their parent.
- Plain Tasks: **list chips** above the search box show one list at a time, or all of them.
- Plain Tasks: ticking a task in To do **pops it and slides it off** to the right; the next task moves up. Finished tasks no longer stay in To do; find them under Done.
- **Themes**: Home → Menu → Theme picks from 17 colour themes (Lavender Haze, Desert Rose, Ocean Depths, Sunset Boulevard, Forest Canopy, Modern Minimalist, Golden Hour, Arctic Frost, Botanical Garden, Tech Innovation, Midnight Galaxy, Pebble & Paper, Midnight Mocha, Sage Notebook, Paper & Ink, Citrus Grove, Nordic Fjord), three of them dark. The change applies at once and is remembered on the device. Lavender Haze is the new default.
- **Redesign in the Desert Rose palette**: blush-cream paper, deep burgundy, clay and dusty rose, with the rounded Nunito font bundled into the app (SIL Open Font License). Soft white cards, pill buttons, and round "pebble" icon buttons in every header.
- Home greets you with the date and shows each app as a large card with its own colour.
- Kronoblok: the week view sits in cards with a clearer tracked-hours total and a "Where the time went" list; tags are cards with large colour swatches; starter tags and the colour picker's first row use dustier tones (tags you already have keep their colours).
- Plain Tasks (phone): To do / Waiting / Done tabs under the title, a Lists button for the side panel, and a floating New task button.
- MochaList: filter by tag with a row of chips, entries as cards with a status pebble, and tag and status picked with chips instead of drop-downs.
- The home-screen widget and the pebbles icon use Lavender Haze.
- Android home-screen widget (4×3, resizable): switch between a Plain Tasks checklist you can tick off and MochaList's In progress and Wish list. It reads your data folder directly and redraws after every change in the app.
- New round "pebbles" app icon.
- Cream-white background throughout; the launcher is now **Home**, with a menu (☰, top right) that holds the Toolbox name and the data folder. App cards no longer show file paths.
- Every app has a Home button (house icon) in its top-right corner.
- Kronoblok: Day, Week and Tags are large pill tabs.
- Plain Tasks: tasks can have a description (`  > text` lines under the task, shown under its title); swipe right to complete, left to delete with Undo; a smaller, rounder check; no pencil button; the completion ripple stays inside the card; the phone title bar says Plain Tasks.
- MochaList: rate by tapping or sliding along five stars, in half steps, instead of a drop-down.
- Old Kronoblok `events` folders are tidied away when your journal already holds all of their history, not only on the first import.

- One shared look: dialogs, sheets and menus are white cards on the paper background instead of green-tinted, with matching corners and focus outlines in all three apps.
- Calendars and date pickers start the week on Monday, like the week view.
- Error messages are plain sentences (no `Bad state:` or `FileSystemException:` prefixes) and appear in a banner with a Reload or Dismiss button.
- Launcher: each app shows the file it will open, the chosen data folder is named in the header, and a first-run card explains what the data folder is. The data-folder browser labels which file belongs to which app.
- Kronoblok: today's timeline opens on the current hour; the selected tag is clearly marked and tapping it again puts it down; a Today button appears beside the date when viewing another day; select mode says what to do next; the week view marks today.
- Plain Tasks: tap anywhere on a task to edit it; due dates and reminders read as "Today, 16:30" or "Tue 3 Nov, 12:23" (the file keeps its original format); new tasks default to the list on screen instead of the last list in the file; Enter saves in the task and list dialogs; phone toolbar has Undo and a menu for Edit file and Reload file.
- MochaList: empty status groups are hidden; deleting or moving an entry offers Undo; the entry menu marks the current status under "Move to"; ratings show as a star; empty and no-match states explain themselves.
- Search boxes in Plain Tasks and MochaList have a clear button.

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
