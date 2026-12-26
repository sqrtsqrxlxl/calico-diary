import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:calico/portable.dart';
import 'package:calico/model.dart';
import 'package:calico/storage.dart';
import 'package:calico/workspace.dart';
import 'support/memory_directory.dart';

class TrackedDirectory extends MemoryDirectory {
  final List<String> writes = [];
  String? failPath;
  @override
  Future<void> write(
    String path,
    String contents, {
    required String? expected,
  }) async {
    if (path == failPath) throw StateError('Interrupted write');
    await super.write(path, contents, expected: expected);
    writes.add(path);
  }
}

void main() {
  scanTests();
  final november = DateTime(2026, 11, 30);
  final december = DateTime(2026, 12, 1);

  test(
    'edits write only the affected month; tag edits only write settings',
    () async {
      final root = TrackedDirectory();
      final journal = Journal(file: DataFile(root, 'Time/kronoblok.json'));
      await journal.initialize();
      final metadata = root.files[journal.file.path];
      await journal.paint(november, [0, 1], 'food');
      final unchanged = root.files[journal.monthPath('2026-11')];
      root.writes.clear();
      await journal.paint(december, [2, 3], 'work');
      expect(root.writes, [journal.monthPath('2026-12')]);
      expect(root.files[journal.monthPath('2026-11')], unchanged);
      expect(root.files[journal.file.path], metadata);
      await journal.undo();
      expect(journal.state.slots.length, 2);
      expect(
        (jsonDecode(root.files[journal.monthPath('2026-12')]!)['slots'] as Map),
        isEmpty,
      );
      root.writes.clear();
      await journal.saveTag(
        const ActivityTag(id: 'food', name: 'Meals', color: 0xff123456),
      );
      expect(root.writes, [journal.file.path]);
      final reopened = Journal(file: journal.file);
      await reopened.initialize();
      expect(reopened.state.tagAt(november, 0)?.name, 'Meals');
      expect(reopened.state.slots, journal.state.slots);
      reopened.dispose();
      journal.dispose();
    },
  );

  test(
    'different months can be edited independently; same-month stale writes fail',
    () async {
      final root = TrackedDirectory();
      final file = DataFile(root, 'kronoblok.json');
      final a = Journal(file: file), b = Journal(file: file);
      await a.initialize();
      await b.initialize();
      await a.paint(november, [0], 'food');
      await b.paint(december, [1], 'work');
      await expectLater(
        b.paint(november, [2], 'work'),
        throwsA(isA<DataChanged>()),
      );
      await a.refresh();
      expect(a.state.slots.length, 2);
      expect(a.canUndo, false);
      await b.refresh();
      await a.saveTag(
        const ActivityTag(id: 'food', name: 'Meals', color: 0xff123456),
      );
      await expectLater(
        b.paint(december, [4], 'food'),
        throwsA(isA<DataChanged>()),
      );
      a.dispose();
      b.dispose();
    },
  );

  test(
    'schema 1 migrates all months, preserves original bytes, and discovers only settings',
    () async {
      final root = TrackedDirectory();
      final legacy = JournalState([])..clock = 123;
      for (final tag in presets['Everyday']!) {
        legacy.tags[tag.id] = tag;
      }
      legacy.slots[slotKey(november, 47)] = 'food';
      legacy.slots[slotKey(december, 0)] = 'work';
      final original = Journal.encode(legacy);
      root.files['Time/personal.json'] = original;
      final workspace = AppWorkspace();
      await workspace.use(root);
      final journal = await workspace.openJournal('Time/personal.json');
      expect(journal.state.slots, legacy.slots);
      expect(journal.state.tags['food']!.color, legacy.tags['food']!.color);
      expect(
        root.files.entries
            .singleWhere((entry) => entry.key.endsWith('.bak'))
            .value,
        original,
      );
      expect(root.files.containsKey('Time/personal.months/2026-11.json'), true);
      expect(root.files.containsKey('Time/personal.months/2026-12.json'), true);
      expect(workspace.candidates[PersonalApp.kronoblok], [
        'Time/personal.json',
      ]);
      final backup = root.files.keys.singleWhere(
        (path) => path.endsWith('.bak'),
      );
      await journal.paint(december, [1], 'food');
      expect(root.files[backup], original);
      journal.dispose();
      workspace.dispose();
    },
  );

  test(
    'interrupted migration retains the old authority and resumes without replacing months',
    () async {
      final root = TrackedDirectory();
      final legacy = JournalState([])..clock = 123;
      for (final tag in presets['Everyday']!) {
        legacy.tags[tag.id] = tag;
      }
      legacy.slots[slotKey(november, 0)] = 'food';
      final original = Journal.encode(legacy);
      root.files['kronoblok.json'] = original;
      root.failPath = 'kronoblok.json';
      final failed = Journal(file: DataFile(root, 'kronoblok.json'));
      await expectLater(failed.initialize(), throwsStateError);
      expect(root.files['kronoblok.json'], original);
      final month = root.files['kronoblok.months/2026-11.json'];
      expect(month, isNotNull);
      failed.dispose();
      root.failPath = null;
      final recovered = Journal(file: DataFile(root, 'kronoblok.json'));
      await recovered.initialize();
      expect(root.files['kronoblok.months/2026-11.json'], month);
      expect(recovered.state.slots, legacy.slots);
      recovered.dispose();
    },
  );

  test(
    'missing or corrupt monthly files do not replace loaded history or get recreated',
    () async {
      final root = TrackedDirectory();
      final journal = Journal(file: DataFile(root, 'kronoblok.json'));
      await journal.initialize();
      await journal.paint(november, [0], 'food');
      final path = journal.monthPath('2026-11');
      final valid = root.files.remove(path)!;
      await expectLater(journal.refresh(), throwsA(isA<FileSystemException>()));
      await expectLater(
        journal.paint(november, [1], 'work'),
        throwsA(isA<DataChanged>()),
      );
      expect(root.files.containsKey(path), false);
      expect(journal.state.slots.length, 1);
      root.files[path] = '{broken';
      await expectLater(journal.refresh(), throwsFormatException);
      expect(journal.state.slots.length, 1);
      expect(root.files[path], '{broken');
      root.files[path] = valid;
      await journal.refresh();
      expect(journal.canUndo, true);
      journal.dispose();
    },
  );

  test(
    'migration refuses differing existing monthly history without overwriting it',
    () async {
      final root = TrackedDirectory();
      final sourceState = JournalState([])..clock = 123;
      for (final tag in presets['Everyday']!) {
        sourceState.tags[tag.id] = tag;
      }
      sourceState.slots[slotKey(november, 0)] = 'food';
      final original = Journal.encode(sourceState);
      root.files['kronoblok.json'] = original;
      final monthly = jsonEncode({
        'schema': 1,
        'app': 'kronoblok_month',
        'revision': 'a' * 32,
        'clock': 123,
        'month': '2026-11',
        'slots': {slotKey(november, 0): 'work'},
      });
      root.files['kronoblok.months/2026-11.json'] = monthly;
      final journal = Journal(file: DataFile(root, 'kronoblok.json'));
      await expectLater(journal.initialize(), throwsA(isA<DataChanged>()));
      expect(root.files['kronoblok.json'], original);
      expect(root.files['kronoblok.months/2026-11.json'], monthly);
      expect(journal.state.slots, isEmpty);
      journal.dispose();
    },
  );

  test(
    'unknown fields survive writes, unsupported and wrong-month files are preserved',
    () async {
      final root = TrackedDirectory();
      var journal = Journal(file: DataFile(root, 'kronoblok.json'));
      await journal.initialize();
      await journal.paint(november, [0], 'food');
      final path = journal.monthPath('2026-11');
      final metadata =
          jsonDecode(root.files['kronoblok.json']!) as Map<String, dynamic>;
      metadata['extension'] = {'hello': 1};
      root.files['kronoblok.json'] = jsonEncode(metadata);
      final month = jsonDecode(root.files[path]!) as Map<String, dynamic>;
      month['extension'] = 'future import';
      root.files[path] = jsonEncode(month);
      await journal.refresh();
      await journal.paint(november, [1], 'food');
      await journal.addPreset('Focus');
      expect(jsonDecode(root.files[path]!)['extension'], 'future import');
      expect(jsonDecode(root.files['kronoblok.json']!)['extension'], {
        'hello': 1,
      });
      journal.dispose();
      month['slots'] = {slotKey(december, 0): 'food'};
      root.files[path] = jsonEncode(month);
      final preserved = Map.of(root.files);
      journal = Journal(file: DataFile(root, 'kronoblok.json'));
      await expectLater(journal.initialize(), throwsFormatException);
      expect(root.files, preserved);
      journal.dispose();
      metadata['schema'] = 99;
      root.files['kronoblok.json'] = jsonEncode(metadata);
      journal = Journal(file: DataFile(root, 'kronoblok.json'));
      await expectLater(journal.initialize(), throwsFormatException);
      expect(jsonDecode(root.files['kronoblok.json']!)['schema'], 99);
      journal.dispose();
    },
  );
}

class ReadCountingDirectory extends MemoryDirectory {
  final List<String> reads = [];
  @override
  Future<String?> read(String path) {
    reads.add(path);
    return super.read(path);
  }
}

void scanTests() {
  test('folder scans list monthly history without reading it', () async {
    final root = ReadCountingDirectory();
    final journal = Journal(file: DataFile(root, 'Time/kronoblok.json'));
    await journal.initialize();
    await journal.paint(DateTime(2026, 11, 30), [0], 'food');
    await journal.paint(DateTime(2026, 12, 1), [0], 'food');
    journal.dispose();
    root.reads.clear();
    final workspace = AppWorkspace();
    await workspace.use(root);
    expect(workspace.candidates[PersonalApp.kronoblok], [
      'Time/kronoblok.json',
    ]);
    expect(root.reads, ['Time/kronoblok.json']);
    expect(
      workspace.entries.map((entry) => entry.path),
      contains('Time/kronoblok.months/2026-12.json'),
    );
    workspace.dispose();
  });

  test('Android reads every month in one request', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(storageChannel, (call) async {
      calls.add(call);
      final names = (call.arguments as Map)['names'] as List;
      if (names.contains('bad.json')) throw PlatformException(code: 'ENCODING');
      return [for (final name in names) name == 'gone.json' ? null : '<$name>'];
    });
    addTearDown(() => messenger.setMockMethodCallHandler(storageChannel, null));
    final folder = AndroidDirectory('content://tree', 'Test');
    expect(await folder.readAll('K/k.months', ['a.json', 'gone.json']), [
      '<a.json>',
      null,
    ]);
    expect(calls.single.method, 'readFiles');
    expect(await folder.readAll('K/k.months', []), isEmpty);
    expect(calls, hasLength(1));
    await expectLater(
      folder.readAll('K/k.months', ['bad.json']),
      throwsFormatException,
    );
    await expectLater(folder.readAll('K', ['../x']), throwsA(anything));
  });
}
