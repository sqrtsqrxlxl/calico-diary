# Calico

Calico is a diary for Android and Windows, modelled on the sort of paper diary that has a weekly timetable and a few pages at the back for lists. I started with the timetable, which became Kronoblok. The other five tools came along as I found more things I wanted to keep in the same diary.

I've been vibe-coding the whole thing with Claude Code. I usually explain in my own words how I'd like something to work, try it out and go back to Claude with whatever I think needs changing. Claude has written all the code and tests that way, and I've had some help from AI with the documentation too.

## What's in it?

| Tool | What it does |
| --- | --- |
| **Kronoblok** | Log your day in half-hour blocks and see weekly totals by tag. |
| **Plain Tasks** | Keep your to-do lists, due dates, priorities and dependencies in [one text file](docs/plain_tasks/SYNTAX.md). You can edit `tasks.txt` in any text editor. |
| **MochaList** | Track books, films, anime and stage shows. Keep a wish list, add notes and rate each title. |
| **Daymark** | Count down to a date or see how long it's been since you last did something. |
| **Tally** | Count up or down by a step you choose. You can correct individual entries later. |
| **Meigen** | Write one line an hour in the margin. I think that's a fairly generous allowance for memorable remarks. |

## Using Calico

Choose **Data folder** when you first open Calico. If you're starting from scratch, an empty folder will do. Each tool creates its files the first time you use it. If you already have a diary, just select the folder it's in.

The interface follows your device language. You can choose English (UK), Simplified Chinese or Japanese under **Menu → Language**.

On Android, Plain Tasks, MochaList, Daymark and Meigen have home screen widgets.

If you set a reminder in Plain Tasks, the time goes into `tasks.txt`. Only Kronoblok sends notifications at the moment.

## Keeping a copy

Back up the whole folder. `kronoblok.json` contains your tags and settings. The actual timetable lives in `kronoblok.months/`, one file per month. Daymark also keeps its pictures in a separate folder.

To use the same diary on your phone and PC, sync the folder with [Syncthing](https://syncthing.net/) and select the local copy on each device. Give it time to finish syncing before you switch devices. Otherwise you may end up with two versions of the same file.

If you're upgrading from Kronoblok or Toolbox, please read the [migration notes](docs/technical-notes.md#upgrade-from-the-separate-apps) first. Some older versions can't open the files once they've been converted.

## Building from source

Once you've set up Flutter for Android or Windows, run the following from the repository root.

```sh
flutter pub get
flutter run
```

For file formats, tests and release builds, see the [technical notes](docs/technical-notes.md).
