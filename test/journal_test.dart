import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/model.dart';
import 'package:kronoblok/storage.dart';
import 'package:kronoblok/workspace.dart';
import 'support/memory_directory.dart';

void main() {
  final day = DateTime(2026, 11, 5);
  test('calendar slots and half-hour summaries', () {
    expect(slotTime(0), '00:00');
    expect(slotTime(47), '23:30');
    expect(slotTime(48), '24:00');
    expect(dayKey(shiftDay(DateTime(2026, 10, 25), 1)), '2026-10-26');
    expect(dayKey(shiftDay(DateTime(2028, 2, 28), 1)), '2028-02-29');
    expect(hoursLabel(3), '1.5h');
  });
  test('monthly JSON survives restart, clear and undo', () async {
    final root = MemoryDirectory();
    final file = DataFile(root, 'Kronoblok/kronoblok.json');
    final journal = Journal(file: file);
    await journal.initialize();
    await journal.paint(day, [0, 1, 47], 'work');
    await journal.paint(day, [1], null);
    await journal.undo();
    expect(root.files.keys, [
      'Kronoblok/kronoblok.json',
      'Kronoblok/kronoblok.months/2026-11.json',
    ]);
    final json = jsonDecode(root.files[file.path]!) as Map;
    expect(json['app'], 'kronoblok');
    expect(json['schema'], 2);
    expect(json.containsKey('slots'), false);
    final month = jsonDecode(root.files[journal.monthPath('2026-11')]!) as Map;
    expect(month['slots'].length, 3);
    expect(json.containsKey('events'), false);
    final reopened = Journal(file: file);
    await reopened.initialize();
    expect(reopened.state.slots, journal.state.slots);
    journal.dispose();
    reopened.dispose();
  });
  test(
    'stale edits are refused, reload reads external changes and resets undo',
    () async {
      final root = MemoryDirectory();
      final file = DataFile(root, 'kronoblok.json');
      final a = Journal(file: file), b = Journal(file: file);
      await a.initialize();
      await b.initialize();
      await a.paint(day, [0], 'work');
      await expectLater(b.paint(day, [1], 'food'), throwsA(isA<DataChanged>()));
      expect(b.state.slots, isEmpty);
      await b.refresh();
      await b.paint(day, [1], 'food');
      await a.refresh();
      expect(a.state.totals(day, 1), {'work': 1, 'food': 1});
      expect(a.canUndo, false);
      a.dispose();
      b.dispose();
    },
  );
  test(
    'no private-copy fallback when folder is unavailable; failed writes do not change state',
    () async {
      final root = MemoryDirectory();
      final journal = Journal(file: DataFile(root, 'kronoblok.json'));
      await journal.initialize();
      root.unavailable = true;
      await expectLater(journal.paint(day, [0], 'work'), throwsStateError);
      expect(journal.state.slots, isEmpty);
      expect(journal.fileError, isNotNull);
      root.unavailable = false;
      await journal.refresh();
      expect(journal.fileError, isNull);
      journal.dispose();
    },
  );
  test(
    'missing and corrupt data are never silently recreated or overwritten',
    () async {
      final root = MemoryDirectory();
      final file = DataFile(root, 'kronoblok.json');
      final journal = Journal(file: file);
      await journal.initialize();
      root.files.clear();
      await expectLater(journal.refresh(), throwsA(isA<FileSystemException>()));
      await expectLater(
        journal.paint(day, [0], 'work'),
        throwsA(isA<DataChanged>()),
      );
      expect(root.files, isEmpty);
      root.files[file.path] = '{broken';
      await expectLater(journal.refresh(), throwsFormatException);
      expect(root.files[file.path], '{broken');
      journal.dispose();
    },
  );
  test(
    'tag archive and presets preserve activity history and chosen colors',
    () async {
      final journal = Journal(
        file: DataFile(MemoryDirectory(), 'kronoblok.json'),
      );
      await journal.initialize();
      await journal.paint(day, [1], 'work');
      await journal.saveTag(
        const ActivityTag(
          id: 'work',
          name: 'Studio',
          color: 0xff123456,
          archived: true,
        ),
      );
      await journal.addPreset('Everyday');
      await journal.addPreset('Focus');
      expect(journal.state.tagAt(day, 1)!.name, 'Studio');
      expect(journal.state.tags['work']!.color, 0xff123456);
      expect(journal.state.activeTags.any((tag) => tag.id == 'work'), false);
      journal.dispose();
    },
  );
  test(
    'real nested app folders are discovered and opened in place without creating duplicate folders',
    () async {
      final directory = await Directory.systemTemp.createTemp('my-apps-test-');
      addTearDown(() => cleanTestDirectory(directory));
      final root = Directory('${directory.path}/My App Data');
      await root.create();
      final data = DiskDirectory(root.path);
      final file = DataFile(data, 'Apps/Time/my-time.json');
      final original = Journal(file: file);
      await original.initialize();
      await original.paint(day, [18], 'work');
      original.dispose();
      await data.write(
        'Apps/Lists/personal.txt',
        '<Todo-List>\nMy Day\n===Tasks===\n[] Buy tea\n',
        expected: null,
      );
      await data.write(
        'Other app/database.json',
        '{"untouched":true}',
        expected: null,
      );
      final workspace = AppWorkspace(
        settingsFile: File('${directory.path}/settings.json'),
      );
      await workspace.use(data);
      expect(workspace.candidates[PersonalApp.kronoblok], [
        'Apps/Time/my-time.json',
      ]);
      expect(workspace.candidates[PersonalApp.tasks], [
        'Apps/Lists/personal.txt',
      ]);
      final loaded = await workspace.openJournal(
        workspace.candidates[PersonalApp.kronoblok]!.single,
      );
      expect(loaded.state.slots[slotKey(day, 18)], 'work');
      final tasks = await workspace.openTasks(
        workspace.candidates[PersonalApp.tasks]!.single,
      );
      await tasks.toggle(tasks.document.tasks.first);
      expect(
        await data.read('Apps/Lists/personal.txt'),
        contains('[x] Buy tea'),
      );
      expect(await data.read('Other app/database.json'), '{"untouched":true}');
      expect(await Directory('${root.path}/Kronoblok').exists(), false);
      expect(await Directory('${root.path}/Plain Tasks').exists(), false);
      loaded.dispose();
      tasks.dispose();
      workspace.dispose();
    },
  );
  test(
    'folder changes open independent databases; known missing files are not seeded again',
    () async {
      final temporary = await Directory.systemTemp.createTemp('my-apps-test-');
      addTearDown(() => cleanTestDirectory(temporary));
      final a = MemoryDirectory(), b = MemoryDirectory();
      final workspace = AppWorkspace(
        settingsFile: File('${temporary.path}/settings.json'),
      );
      await workspace.use(a);
      final first = await workspace.openJournal(
        workspace.defaultPath(PersonalApp.kronoblok),
      );
      await first.paint(day, [0], 'work');
      first.dispose();
      await workspace.use(b);
      final second = await workspace.openJournal(
        workspace.defaultPath(PersonalApp.kronoblok),
      );
      expect(second.state.slots, isEmpty);
      second.dispose();
      b.files.clear();
      await expectLater(
        workspace.openJournal(workspace.bindings[PersonalApp.kronoblok]!),
        throwsA(isA<FileSystemException>()),
      );
      expect(b.files, isEmpty);
      workspace.dispose();
    },
  );
  test(
    'legacy event migration creates one JSON, removes the imported events, and never merges private data into an existing database',
    () async {
      final temporary = await Directory.systemTemp.createTemp('my-apps-test-');
      addTearDown(() => cleanTestDirectory(temporary));
      final support = Directory('${temporary.path}/support');
      await Directory('${support.path}/data/events').create(recursive: true);
      final event = JournalEvent(
        id: 'a' * 32,
        clock: 5,
        changes: [
          Change(
            'tag',
            'work',
            presets['Everyday']!.firstWhere((tag) => tag.id == 'work').toJson(),
          ),
          Change('slot', slotKey(day, 0), 'work'),
        ],
      );
      final legacy = File('${support.path}/data/events/${event.filename}');
      await legacy.writeAsString(event.encode());
      final root = MemoryDirectory();
      final workspace = AppWorkspace(
        settingsFile: File('${temporary.path}/settings.json'),
        support: support,
      );
      await workspace.use(root);
      final migrated = await workspace.openJournal('Kronoblok/kronoblok.json');
      expect(migrated.state.slots[slotKey(day, 0)], 'work');
      expect(await legacy.exists(), false);
      expect(await Directory('${support.path}/data/events').exists(), false);
      migrated.dispose();
      // Events that were not imported are left alone.
      await legacy.parent.create();
      await legacy.writeAsString(event.encode());
      final other = MemoryDirectory();
      final clean = Journal(file: DataFile(other, 'kronoblok.json'));
      await clean.initialize();
      clean.dispose();
      await workspace.use(other);
      final existing = await workspace.openJournal('kronoblok.json');
      expect(existing.state.slots, isEmpty);
      expect(await legacy.readAsString(), event.encode());
      existing.dispose();
      workspace.dispose();
    },
  );
  test(
    'events imported from the data folder are deleted; other files stay',
    () async {
      JournalEvent event(String id, int slot) => JournalEvent(
        id: id * 32,
        clock: 5,
        changes: [
          Change(
            'tag',
            'work',
            presets['Everyday']!.firstWhere((tag) => tag.id == 'work').toJson(),
          ),
          Change('slot', slotKey(day, slot), 'work'),
        ],
      );
      final shared = MemoryDirectory();
      for (final (id, slot) in [('a', 0), ('b', 1)]) {
        final value = event(id, slot);
        shared.files['Time/events/${value.filename}'] = value.encode();
      }
      final workspace = AppWorkspace();
      await workspace.use(shared);
      expect(
        workspace.defaultPath(PersonalApp.kronoblok),
        'Time/kronoblok.json',
      );
      final journal = await workspace.openJournal('Time/kronoblok.json');
      expect(journal.state.slots[slotKey(day, 0)], 'work');
      expect(journal.state.slots[slotKey(day, 1)], 'work');
      expect(
        shared.files.keys.where((path) => path.startsWith('Time/events/')),
        isEmpty,
      );
      expect(workspace.legacyEventPaths, isEmpty);
      journal.dispose();
      final reopened = await workspace.openJournal('Time/kronoblok.json');
      expect(reopened.state.slots.length, 2);
      reopened.dispose();

      final kept = MemoryDirectory();
      final value = event('c', 2);
      kept.files['events/${value.filename}'] = value.encode();
      kept.files['events/notes.txt'] = 'mine';
      await workspace.use(kept);
      final other = await workspace.openJournal('kronoblok.json');
      expect(other.state.slots[slotKey(day, 2)], 'work');
      expect(kept.files.containsKey('events/${value.filename}'), false);
      expect(kept.files['events/notes.txt'], 'mine');
      other.dispose();
      workspace.dispose();
    },
  );
  test(
    'a leftover events folder beside an existing journal is removed only once the journal holds it',
    () async {
      JournalEvent event(String id, int slot) => JournalEvent(
        id: id * 32,
        clock: 5,
        changes: [
          Change(
            'tag',
            'work',
            presets['Everyday']!.firstWhere((tag) => tag.id == 'work').toJson(),
          ),
          Change('slot', slotKey(day, slot), 'work'),
        ],
      );
      final root = MemoryDirectory();
      final first = event('a', 0);
      root.files['events/${first.filename}'] = first.encode();
      final workspace = AppWorkspace();
      await workspace.use(root);
      (await workspace.openJournal('kronoblok.json')).dispose();
      expect(root.files.keys.where((p) => p.startsWith('events/')), isEmpty);

      // A synced copy brings the old file back after the import.
      root.files['events/${first.filename}'] = first.encode();
      // And one with history the journal does not have.
      final unknown = event('b', 9);
      root.files['other/events/${unknown.filename}'] = unknown.encode();
      await workspace.use(root);
      expect(workspace.legacyEventPaths, hasLength(2));
      final journal = await workspace.openJournal('kronoblok.json');
      expect(root.files.containsKey('events/${first.filename}'), false);
      expect(root.files.containsKey('other/events/${unknown.filename}'), true);
      expect(journal.state.slots.containsKey(slotKey(day, 9)), false);
      journal.dispose();
      workspace.dispose();
    },
  );
}

Future<void> cleanTestDirectory(Directory directory) async {
  final resolved = await directory.resolveSymbolicLinks();
  final temporaryRoot = await Directory.systemTemp.resolveSymbolicLinks();
  if (!resolved.startsWith('$temporaryRoot${Platform.pathSeparator}') ||
      !directory.uri.pathSegments
          .where((part) => part.isNotEmpty)
          .last
          .startsWith('my-apps-test-')) {
    throw StateError('Unsafe cleanup path');
  }
  await Directory(resolved).delete(recursive: true);
}
