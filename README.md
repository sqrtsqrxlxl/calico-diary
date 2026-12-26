# calico

calico is a personal organiser for Android and Windows. It started as a time tracker called Kronoblok. There are six tools now, all of which save their data in a folder you choose.

## What's in it?

| Tool | What it does |
| --- | --- |
| **Kronoblok** | Record how you spent the day in half-hour blocks. The week view adds up the time for each tag. |
| **Plain Tasks** | Keep multiple to-do lists in one [plain text file](docs/plain_tasks/SYNTAX.md). Tasks can have due dates, priorities and dependencies. |
| **MochaList** | Keep track of books, films, anime and shows. You can leave a rating or a note. |
| **Daymark** | Count down to a date or check how long it's been since you last did something. For example, when did you last change the sheets? |
| **Tally** | Keep a running count. You can set the step size and correct individual entries later. |
| **Meigen** | Write one line an hour. If you have two brilliant thoughts in quick succession, please remember the second one. |

The interface is available in English (UK), Simplified Chinese and Japanese. It follows your device language by default. You can change it under **Menu → Language**.

## Getting started

Open **Data folder** and choose a folder for your diary. An empty one is fine. Each tool creates its own files the first time you open it. If you already have a calico folder, select it and calico will use the files where they are.

On Android, you can add home screen widgets for Plain Tasks, MochaList, Daymark and Meigen.

Kronoblok can send **reminders**. Plain Tasks saves reminder times in the text file but doesn't send notifications yet.

## Backups and sync

To back up your diary, copy the **whole data folder**. Kronoblok stores each month's records separately, and Daymark keeps photos next to its data file.

You can sync the folder between devices with [Syncthing](https://syncthing.net/). Select the local copy on each device and let it finish syncing before you switch over. Editing the same file on both devices at once can leave you with two conflicting copies.

If you're upgrading from an older version of Kronoblok or Toolbox, read the [migration notes](docs/technical-notes.md#upgrade-from-the-separate-apps) first. Some file format changes are one-way.

## Building from source

With Flutter set up for your target platform, run these commands from the repository root.

```sh
flutter pub get
flutter run
```

For file formats, tests and release builds, see the [technical notes](docs/technical-notes.md).

## About the project

I made calico for my own use. I decide what goes in it and test the results. Claude Code wrote the code and tests. I also use AI to help with the documentation.
