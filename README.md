# calico

calico is a diary for Android and Windows. If you're wondering what sort of diary, I had a paper one in mind. The kind with a weekly timetable, a few pages for lists and a little space in the margin.

I made it for my own use. It started with Kronoblok, and I kept finding things I wanted to put in the same diary.

## What's in it?

**Kronoblok** is the timetable. Each square is half an hour. You colour it in according to what you actually did, then check the weekly totals for each tag.

**Plain Tasks** keeps all your to-do lists in [one text file](docs/plain_tasks/SYNTAX.md). It supports due dates, priorities and dependencies. You can also open `tasks.txt` in your usual text editor.

**MochaList** is for books, films, anime and stage shows. It keeps track of what's on your wish list, what you've started and what you thought of it. Ratings are optional.

**Daymark** counts days in either direction. You can count down to a concert or check how long it's been since you last changed the sheets.

**Tally** is a counter. You can choose how much to add or subtract each time. If you spot a mistake a week later, you can go back and correct that particular entry.

**Meigen** is the space in the margin. You get one line an hour. I think that's a fairly generous allowance for memorable remarks.

## Using calico

Choose **Data folder** when you first open calico. If you're starting from scratch, an empty folder will do. Each tool creates its files the first time you use it. If you already have a diary, just select the folder it's in.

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

I used Claude Code to write the code and tests. I specify how calico should work and check the results. I also use AI to help write the documentation.
