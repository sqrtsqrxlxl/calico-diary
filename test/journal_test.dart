import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/model.dart';
import 'package:kronoblok/storage.dart';

class MemoryFolder implements EventFolder {
  final Map<String, String> files = {};
  bool unavailable = false;
  bool writeBlocked = false;
  @override
  Future<Map<String, String>> read() async {
    if (unavailable) throw const FileSystemException('Offline');
    return Map.of(files);
  }

  @override
  Future<void> write(String name, String contents) async {
    if (unavailable || writeBlocked) throw const FileSystemException('Offline');
    if (files.containsKey(name) && files[name] != contents) {
      throw StateError('Conflict');
    }
    files[name] = contents;
  }
}

void main() {
  final day = DateTime(2026, 11, 3);

  test('48 slots, calendar transitions, and half-hour summaries', () {
    expect(slotTime(0), '00:00');
    expect(slotTime(47), '23:30');
    expect(slotTime(48), '24:00');
    expect(dayKey(shiftDay(DateTime(2026, 10, 25), 1)), '2026-10-26');
    expect(dayKey(shiftDay(DateTime(2028, 2, 28), 1)), '2028-02-29');
    expect(dayKey(shiftDay(DateTime(2026, 12, 31), 1)), '2027-01-01');
    expect(hoursLabel(3), '1.5h');
    expect(hoursLabel(48), '24h');
  });

  test(
    'real files survive restart, clear and undo; temp files are ignored',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'kronoblok-test-',
      );
      addTearDown(() => cleanTestDirectory(directory));
      final folder = DiskFolder(directory.path);
      final journal = Journal(local: folder);
      await journal.initialize();
      await journal.paint(day, [0, 1, 47], 'work');
      await journal.paint(day, [1], null);
      expect(journal.state.totals(day, 1), {'work': 2});
      await journal.undo();
      expect(journal.state.totals(day, 1), {'work': 3});
      await File('${folder.directory.path}/incomplete.tmp').writeAsString('{');
      final reopened = Journal(local: DiskFolder(directory.path));
      await reopened.initialize();
      expect(reopened.state.slots, journal.state.slots);
      expect(reopened.state.activeTags.length, 6);
      journal.dispose();
      reopened.dispose();
    },
  );

  test(
    'two offline devices merge separate blocks and converge on same-block edits',
    () async {
      final phoneFolder = MemoryFolder(), pcFolder = MemoryFolder();
      final sharedPhone = MemoryFolder(), sharedPc = MemoryFolder();
      final phone = Journal(
        local: phoneFolder,
        folderFactory: (_) => sharedPhone,
      );
      final pc = Journal(local: pcFolder, folderFactory: (_) => sharedPc);
      addTearDown(phone.dispose);
      addTearDown(pc.dispose);
      await phone.initialize();
      await pc.initialize();
      await phone.connect('phone');
      await pc.connect('pc');
      await phone.paint(day, [18, 19], 'work');
      await pc.paint(day, [20], 'food');
      await phone.paint(day, [21], 'life');
      await pc.paint(day, [21], 'rest');
      // Syncthing copies immutable files in both directions, in any arrival order.
      sharedPhone.files.addAll(sharedPc.files);
      sharedPc.files.addAll(sharedPhone.files);
      await pc.refresh();
      await phone.refresh();
      expect(phone.state.slots, pc.state.slots);
      expect(phone.state.slots[slotKey(day, 18)], 'work');
      expect(phone.state.slots[slotKey(day, 20)], 'food');
      // Offline edits have no causal order across devices. Their logical clocks
      // may tie or advance within one wall-clock tick; both replicas must agree.
      expect(phone.state.slots[slotKey(day, 21)], isIn(['life', 'rest']));
      expect(
        phone.state.totals(day, 1).values.fold<int>(0, (a, b) => a + b),
        4,
      );
    },
  );

  test(
    'same-clock events resolve by id, regardless of arrival order; clear is durable',
    () {
      final a = JournalEvent(
        id: 'a' * 32,
        clock: 5,
        changes: [Change('slot', slotKey(day, 0), 'work')],
      );
      final b = JournalEvent(
        id: 'b' * 32,
        clock: 5,
        changes: [Change('slot', slotKey(day, 0), null)],
      );
      expect(JournalState([a, b]).slots, isEmpty);
      expect(JournalState([b, a]).slots, isEmpty);
    },
  );

  test(
    'unavailable shared folder keeps local edits, then catches up',
    () async {
      final local = MemoryFolder(), shared = MemoryFolder();
      final journal = Journal(local: local, folderFactory: (_) => shared);
      addTearDown(journal.dispose);
      await journal.initialize();
      await journal.connect('shared');
      shared.unavailable = true;
      await journal.paint(day, [16, 17], 'work');
      expect(journal.syncError, isNotNull);
      final restart = Journal(local: local);
      await restart.initialize();
      expect(restart.state.totals(day, 1), {'work': 2});
      restart.dispose();
      shared.unavailable = false;
      await journal.refresh();
      expect(journal.syncError, isNull);
      expect(shared.files.keys.toSet(), local.files.keys.toSet());
    },
  );

  test(
    'corrupt or future-schema shared files are preserved; local logging still works',
    () async {
      final local = MemoryFolder(), shared = MemoryFolder();
      final journal = Journal(local: local, folderFactory: (_) => shared);
      addTearDown(journal.dispose);
      await journal.initialize();
      await journal.connect('shared');
      final name = 'evt-${'e' * 32}.json';
      shared.files[name] = '{"schema":2}';
      await journal.refresh();
      expect(journal.syncError, contains('preserved'));
      await journal.paint(day, [10], 'move');
      expect(journal.state.slots[slotKey(day, 10)], 'move');
      expect(shared.files[name], '{"schema":2}');
      expect(local.files.containsKey(name), false);
    },
  );

  test(
    'archiving keeps history; restoring and adding presets do not overwrite edits',
    () async {
      final journal = Journal(local: MemoryFolder());
      addTearDown(journal.dispose);
      await journal.initialize();
      await journal.paint(day, [1], 'work');
      const custom = ActivityTag(
        id: 'work',
        name: 'Studio',
        color: 0xff123456,
        archived: true,
      );
      await journal.saveTag(custom);
      expect(journal.state.activeTags.any((tag) => tag.id == 'work'), false);
      expect(journal.state.tagAt(day, 1)?.name, 'Studio');
      await journal.addPreset('Everyday');
      await journal.addPreset('Focus');
      expect(journal.state.tags['work']!.name, 'Studio');
      expect(journal.state.tags.length, 11);
      expect(journal.state.totals(day, 1), {'work': 1});
    },
  );

  test(
    'fresh-device starter tags cannot overwrite synced custom tags',
    () async {
      final shared = MemoryFolder();
      final first = Journal(
        local: MemoryFolder(),
        folderFactory: (_) => shared,
      );
      final fresh = Journal(
        local: MemoryFolder(),
        folderFactory: (_) => shared,
      );
      addTearDown(first.dispose);
      addTearDown(fresh.dispose);
      await first.initialize();
      await first.saveTag(
        const ActivityTag(id: 'work', name: 'Research', color: 0xff123456),
      );
      await first.connect('shared');
      await fresh.initialize();
      await fresh.connect('shared');
      await first.refresh();
      expect(fresh.state.tags['work']!.name, 'Research');
      expect(first.state.tags['work']!.name, 'Research');
    },
  );

  test(
    'rapid edits are serialized and a failed disk write is never shown as saved',
    () async {
      final disk = MemoryFolder();
      final journal = Journal(local: disk);
      addTearDown(journal.dispose);
      await journal.initialize();
      await Future.wait(
        List.generate(48, (i) => journal.paint(day, [i], 'work')),
      );
      expect(journal.state.totals(day, 1), {'work': 48});
      disk.unavailable = true;
      await expectLater(
        journal.paint(day, [0], null),
        throwsA(isA<FileSystemException>()),
      );
      expect(journal.state.slots[slotKey(day, 0)], 'work');
      disk.unavailable = false;
      await journal.paint(day, [0], null);
      expect(journal.state.totals(day, 1), {'work': 47});
    },
  );

  test('event decoder rejects malformed dates and out-of-range blocks', () {
    for (final key in [
      '2026-02-30/00',
      '2026-11-03/48',
      '2026-11-03/-1',
      'bad/00',
    ]) {
      final event = JournalEvent(
        id: 'c' * 32,
        clock: 1,
        changes: [Change('slot', key, 'work')],
      );
      expect(
        () => JournalEvent.decode(event.encode(), event.filename),
        throwsFormatException,
      );
    }
  });

  test(
    'folder connection survives restart and disconnect preserves real journal files',
    () async {
      final directory = await Directory.systemTemp.createTemp(
        'kronoblok-test-',
      );
      addTearDown(() => cleanTestDirectory(directory));
      final config = File('${directory.path}/settings.json');
      final sharedPath = '${directory.path}/shared';
      final journal = Journal(
        local: DiskFolder('${directory.path}/local'),
        configFile: config,
      );
      await journal.initialize();
      await journal.connect(sharedPath);
      await journal.paint(day, [0, 47], 'sleep');
      journal.dispose();
      final reopened = Journal(
        local: DiskFolder('${directory.path}/local'),
        configFile: config,
      );
      await reopened.initialize();
      expect(reopened.sharedPath, sharedPath);
      expect(reopened.syncError, isNull);
      expect(reopened.state.totals(day, 1), {'sleep': 2});
      final desktop = Journal(local: DiskFolder('${directory.path}/desktop'));
      await desktop.initialize();
      await desktop.connect(sharedPath);
      expect(desktop.state.slots, reopened.state.slots);
      await reopened.disconnect();
      reopened.dispose();
      desktop.dispose();
      final disconnected = Journal(
        local: DiskFolder('${directory.path}/local'),
        configFile: config,
      );
      await disconnected.initialize();
      expect(disconnected.sharedPath, isNull);
      expect(disconnected.state.totals(day, 1), {'sleep': 2});
      disconnected.dispose();
    },
  );

  test(
    'incoming edits are only displayed after their local copy is durable',
    () async {
      final local = MemoryFolder(), shared = MemoryFolder();
      final journal = Journal(local: local, folderFactory: (_) => shared);
      addTearDown(journal.dispose);
      await journal.initialize();
      final event = JournalEvent(
        id: 'd' * 32,
        clock: 10,
        changes: [Change('slot', slotKey(day, 18), 'work')],
      );
      shared.files[event.filename] = event.encode();
      local.writeBlocked = true;
      await journal.connect('shared');
      expect(journal.syncError, isNotNull);
      expect(journal.state.slots, isEmpty);
      local.writeBlocked = false;
      await journal.refresh();
      expect(journal.syncError, isNull);
      expect(journal.state.slots[slotKey(day, 18)], 'work');
      expect(local.files[event.filename], event.encode());
    },
  );
}

Future<void> cleanTestDirectory(Directory directory) async {
  final resolved = await directory.resolveSymbolicLinks();
  final tempRoot = await Directory.systemTemp.resolveSymbolicLinks();
  if (!resolved.startsWith('$tempRoot${Platform.pathSeparator}') ||
      !directory.uri.pathSegments
          .where((part) => part.isNotEmpty)
          .last
          .startsWith('kronoblok-test-')) {
    throw StateError('Refusing to remove a directory outside the test sandbox');
  }
  await Directory(resolved).delete(recursive: true);
}
