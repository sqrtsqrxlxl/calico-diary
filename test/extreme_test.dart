import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:calico/apps/daymark/controller.dart';
import 'package:calico/apps/daymark/model.dart';
import 'package:calico/apps/media_log/model.dart';
import 'package:calico/apps/media_log/controller.dart';
import 'package:calico/apps/meigen/controller.dart';
import 'package:calico/apps/meigen/model.dart';
import 'package:calico/apps/plain_tasks/controller.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/apps/plain_tasks/outline.dart';
import 'package:calico/apps/tally/controller.dart';
import 'package:calico/apps/tally/decimal.dart';
import 'package:calico/apps/tally/model.dart';
import 'package:calico/apps/tally/view.dart' show parseAmount;
import 'package:calico/app.dart' show JournalHome, KronoblokApp;
import 'package:calico/calendar.dart';
import 'package:calico/model.dart' show ActivityTag;
import 'package:calico/reminder.dart';
import 'package:calico/portable.dart';
import 'package:calico/storage.dart';
import 'package:calico/suite.dart' show ToolboxApp;
import 'package:calico/tool_page.dart' show DateButton, StoredLength;
import 'package:calico/workspace.dart';
import 'package:flutter/material.dart'
    show AppLifecycleState, MaterialApp, Scaffold, SizedBox, TextField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'language_test.dart' show loadFonts;
import 'support/fake_clock.dart';
import 'support/memory_directory.dart';

/// Holds each write until it is let go, like a slow phone or a synced folder.
class SlowDirectory extends MemoryDirectory {
  Completer<void>? gate;
  @override
  Future<void> write(
    String path,
    String contents, {
    required String? expected,
  }) async {
    await gate?.future;
    return super.write(path, contents, expected: expected);
  }
}

void main() {
  group('folder', () {
    late Directory temp;
    setUp(() => temp = Directory.systemTemp.createTempSync('calico-extreme'));
    tearDown(() => temp.deleteSync(recursive: true));
    File put(String path, List<int> bytes) => File('${temp.path}/$path')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes);

    test('a text file in another encoding does not block the folder', () async {
      put('notes.txt', [0xff, 0xfe, 0x41, 0x00, 0x42, 0x00]);
      put('old.txt', [0xc4, 0xe3, 0xba, 0xc3]); // GBK
      put('strange.json', [0xc4, 0xe3]);
      put('Tally/tally.json', utf8.encode(const TallyDocument().encode()));
      final workspace = AppWorkspace();
      await workspace.use(DiskDirectory(temp.path));
      expect(workspace.candidates[PersonalApp.tally], ['Tally/tally.json']);
      expect(workspace.candidates[PersonalApp.tasks], isEmpty);
      workspace.dispose();
    });

    test('an app file in another encoding is found, said and kept', () async {
      final bytes = [0xc4, 0xe3, 0xba, 0xc3];
      final tasks = put('Plain Tasks/tasks.txt', bytes);
      final media = put('MochaList/mochalist.json', bytes);
      final workspace = AppWorkspace();
      await workspace.use(DiskDirectory(temp.path));
      expect(workspace.candidates[PersonalApp.tasks], isNotEmpty);
      expect(workspace.candidates[PersonalApp.media], isNotEmpty);
      try {
        await workspace.openMedia('MochaList/mochalist.json');
        fail('opened');
      } catch (e) {
        expect(describeError(e), isNot(contains('offset')));
      }
      await expectLater(
        workspace.openTasks('Plain Tasks/tasks.txt'),
        throwsA(anything),
      );
      expect(tasks.readAsBytesSync(), bytes);
      expect(media.readAsBytesSync(), bytes);
      workspace.dispose();
    });

    test('a read-only file is refused and nothing is left behind', () async {
      final file = put(
        'Tally/tally.json',
        utf8.encode(const TallyDocument().encode()),
      );
      final before = file.readAsBytesSync();
      Process.runSync('attrib', ['+R', file.path.replaceAll('/', r'\')]);
      final model = TallyController(
        DataFile(DiskDirectory(temp.path), 'Tally/tally.json'),
      );
      await model.initialize();
      Object? problem;
      try {
        await model.save(
          Counter(
            id: 'a',
            name: 'A',
            createdAt: '2026-01-01T00:00:00.000Z',
            step: Decimal.one,
          ),
        );
      } catch (e) {
        problem = e;
      }
      Process.runSync('attrib', ['-R', file.path.replaceAll('/', r'\')]);
      printOnFailure('$problem');
      expect(problem, isNotNull);
      expect(file.readAsBytesSync(), before);
      expect(model.document.counters, isEmpty);
      expect(file.parent.listSync().length, 1);
      model.dispose();
    });

    test('a folder that disappears is reported, and recovers', () async {
      put('Tally/tally.json', utf8.encode(const TallyDocument().encode()));
      final model = TallyController(
        DataFile(DiskDirectory(temp.path), 'Tally/tally.json'),
      );
      await model.initialize();
      final away = Directory('${temp.path}-away');
      temp.renameSync(away.path);
      await expectLater(model.refresh(), throwsA(anything));
      expect(model.error, isNotNull);
      expect(temp.existsSync(), false);
      away.renameSync(temp.path);
      await model.refresh();
      expect(model.error, null);
      model.dispose();
    });
  });

  group('damaged files are explained in words', () {
    for (final (app, name) in [
      (PersonalApp.kronoblok, 'kronoblok.json'),
      (PersonalApp.media, 'mochalist.json'),
      (PersonalApp.daymark, 'daymark.json'),
      (PersonalApp.tally, 'tally.json'),
    ]) {
      for (final damage in [
        '',
        '{"schema": 1, "app',
        '[]',
        'null',
        '{}',
        '\u0000\u0000',
      ]) {
        test('$name holding ${jsonEncode(damage)}', () async {
          final root = MemoryDirectory()..files[name] = damage;
          final workspace = AppWorkspace();
          await workspace.use(root);
          Object? problem;
          try {
            switch (app) {
              case PersonalApp.kronoblok:
                await workspace.openJournal(name);
              case PersonalApp.media:
                await workspace.openMedia(name);
              case PersonalApp.daymark:
                await workspace.openDaymark(name);
              default:
                await workspace.openTally(name);
            }
          } catch (e) {
            problem = e;
          }
          expect(problem, isNotNull);
          final said = describeError(problem!);
          expect(said, isNot(contains('character')), reason: said);
          expect(said, isNot(contains('subtype')), reason: said);
          expect(root.files[name], damage);
          workspace.dispose();
        });
      }
    }
  });

  group('daymark', () {
    test('undoing the second of two queued resets leaves the first', () async {
      final root = SlowDirectory();
      final clock = FakeClock(DateTime.utc(2027, 1, 10, 9));
      final model = DaymarkController(DataFile(root, 'd.json'), clock: clock);
      await model.initialize();
      await model.save(
        Daymark(
          id: 'a',
          title: 'Sheets',
          createdAt: '2026-12-01T00:00:00.000Z',
          resettable: true,
          date: DateTime.utc(2027, 1, 1),
        ),
      );
      root.gate = Completer();
      final first = model.reset('a');
      await Future<void>.delayed(Duration.zero);
      clock.pass(const Duration(seconds: 2));
      final second = model.reset('a');
      root.gate!.complete();
      expect(await first, true);
      expect(await second, true);
      await model.undo();
      final entry = model.document.find('a')!;
      expect(entry.records.length, 2);
      expect(entry.date, DateTime.utc(2027, 1, 10));
      await model.undo();
      expect(model.document.find('a')!.date, DateTime.utc(2027, 1, 1));
      model.dispose();
    });

    test('200 resets and undos in a row settle where they began', () async {
      final clock = FakeClock(DateTime.utc(2027, 1, 10, 9));
      final model = DaymarkController(
        DataFile(MemoryDirectory(), 'd.json'),
        clock: clock,
      );
      await model.initialize();
      await model.save(
        Daymark(
          id: 'a',
          title: 'x',
          createdAt: '2026-12-01T00:00:00.000Z',
          resettable: true,
        ),
      );
      for (var i = 0; i < 200; i++) {
        clock.pass(const Duration(hours: 7));
        expect(await model.reset('a'), true);
        await model.undo();
      }
      expect(model.document.find('a')!.records, isEmpty);
      expect(model.document.find('a')!.date, null);
      model.dispose();
    });

    test('midnight that a clock change skips still starts its own day', () {
      // Havana: 14 March 2027 goes from 00:00 to 01:00, at 05:00 UTC.
      final clock = FakeClock(
        DateTime.utc(2027, 3, 13, 12),
        offset: (utc) => utc.isBefore(DateTime.utc(2027, 3, 14, 5))
            ? const Duration(hours: -5)
            : const Duration(hours: -4),
      );
      final start = clock.startOf(DateTime.utc(2027, 3, 14));
      expect(start, DateTime.utc(2027, 3, 14, 5));
      expect(dayOf(clock.local(start)), DateTime.utc(2027, 3, 14));
      // Cairo: 30 April 2027 goes from 00:00 to 01:00, at 22:00 UTC.
      clock.offset = (utc) => utc.isBefore(DateTime.utc(2027, 4, 29, 22))
          ? const Duration(hours: 2)
          : const Duration(hours: 3);
      expect(
        clock.startOf(DateTime.utc(2027, 4, 30)),
        DateTime.utc(2027, 4, 29, 22),
      );
    });

    test('every repeat agrees with counting day by day', () {
      for (final repeat in [
        Repeat.daily,
        Repeat.weekly,
        Repeat.monthly,
        Repeat.yearly,
      ]) {
        for (final every in [1, 2, 3, 7, 11]) {
          for (final anchor in [
            '2028-02-29',
            '2027-01-31',
            '2027-12-29',
            '1804-02-29',
          ]) {
            final entry = Daymark(
              id: 'a',
              title: 'x',
              createdAt: '2026-12-01T00:00:00.000Z',
              date: parseDay(anchor),
              repeat: repeat,
              every: every,
              weekdays: repeat == Repeat.weekly ? {1, 3, 7} : const {},
            );
            var today = DateTime.utc(2027, 11, 1);
            DateTime? last;
            for (var i = 0; i < 1500; i++, today = addDays(today, 1)) {
              final next = entry.occurrence(today);
              expect(next.isBefore(today), false);
              expect(entry.occurrence(next), next);
              if (last != null && !last.isBefore(today)) expect(next, last);
              if (repeat == Repeat.monthly || repeat == Repeat.yearly) {
                expect(
                  next,
                  dayInMonth(next.year, next.month, entry.date!.day),
                );
              }
              last = next;
              final clock = FakeClock(today.add(const Duration(hours: 12)));
              final span = entry.span(clock)!;
              expect(
                span.from.isBefore(span.to),
                true,
                reason: '$repeat $every $anchor $today',
              );
              final p = entry.progress(clock);
              expect(p >= 0 && p <= 1, true);
              if (next == today) continue;
              expect(
                !span.from.isAfter(today) || today.isBefore(entry.date!),
                true,
                reason: '$repeat $every $anchor $today ${span.from}',
              );
            }
          }
        }
      }
    });

    test('dates at either end of the picker count in every unit', () {
      for (final date in [
        '1800-01-01',
        '2200-12-31',
        '0001-01-01',
        '9999-12-31',
      ]) {
        for (final unit in CountUnit.values) {
          final entry = Daymark(
            id: 'a',
            title: 'x',
            createdAt: '2026-12-01T00:00:00.000Z',
            date: parseDay(date),
          );
          expect(
            entry.count(FakeClock(DateTime.utc(2026, 12, 26, 12)), unit).text,
            isNotEmpty,
          );
        }
      }
    });
  });

  group('tally', () {
    test('huge, tiny and negative amounts stay exact', () async {
      final model = TallyController(DataFile(MemoryDirectory(), 't.json'));
      await model.initialize();
      await model.save(
        Counter(
          id: 'a',
          name: '👩‍👩‍👧‍👦' * 100,
          createdAt: '2026-01-01T00:00:00.000Z',
          step: Decimal.parse('0.000001'),
        ),
      );
      for (final text in [
        '999999999999.999999',
        '-999999999999.999999',
        '0.000001',
        '-0',
        '−5',
        '.5',
        '5.',
      ]) {
        await model.add('a', Decimal.parse(text));
      }
      expect('${model.document.counters.single.total}', '0.500001');
      for (final bad in [
        '',
        '.',
        '-',
        '1e9',
        'NaN',
        '1.0000001',
        '1234567890123',
        '1 2',
      ]) {
        expect(() => Decimal.parse(bad), throwsFormatException, reason: bad);
      }
      model.dispose();
    });

    test('full-width digits and signs are read like plain ones', () {
      expect('${parseAmount('１２３')}', '123');
      expect('${parseAmount('－１．５')}', '-1.5');
      expect('${parseAmount('＋０，２５')}', '0.25');
      expect(() => parseAmount('１，０００'), throwsFormatException);
      expect(() => parseAmount('一'), throwsFormatException);
    });

    test('20,000 changes save in reasonable time', () async {
      final root = MemoryDirectory();
      final model = TallyController(DataFile(root, 't.json'));
      await model.initialize();
      await model.save(
        Counter(
          id: 'a',
          name: 'a',
          createdAt: '2026-01-01T00:00:00.000Z',
          step: Decimal.one,
          changes: [
            for (var i = 0; i < 20000; i++)
              TallyChange(
                id: '$i',
                at: DateTime.utc(2020).add(Duration(hours: i)),
                amount: Decimal.one,
              ),
          ],
        ),
      );
      final watch = Stopwatch()..start();
      await model.add('a', Decimal.one);
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      expect('${model.document.counters.single.total}', '20001');
      model.dispose();
    });
  });

  group('meigen', () {
    test('any one line comes back as it was written', () async {
      final clock = FakeClock(DateTime.utc(2027));
      final root = MemoryDirectory();
      final model = MeigenController(DataFile(root, 'm.md'), clock: clock);
      await model.initialize();
      final lines = [
        'a' * 100000,
        '👨‍👩‍👧‍👦' * 2000,
        'שלום עולם‎ مرحبا بالعالم',
        '- 2026-12-26T17:41:30.000+00:00 · x <!-- 0123456789abcdef0123456789abcdef -->',
        '<!-- 0123456789abcdef0123456789abcdef deleted 2026-12-26T17:41:30.000Z -->',
        '# heading',
        'tab\there',
        'e\u0301 \u202e reversed',
      ];
      for (final line in lines) {
        await model.submit(line);
        clock.pass(cooldown);
      }
      final read = MeigenDocument.decode(root.files['m.md']!);
      expect(read.visible.map((l) => l.text), lines.reversed);
      expect(read.notes, ['# Meigen', '']);
      model.dispose();
    });

    Future<MeigenController> meigen(
      MemoryDirectory root,
      FakeClock clock, [
      File? ahead,
    ]) async {
      final model = MeigenController(
        DataFile(root, 'm.md'),
        clock: clock,
        aheadFile: ahead,
      );
      await model.initialize();
      return model;
    }

    test('a line from a clock a year ahead waits one hour, once', () async {
      final temp = Directory.systemTemp.createTempSync('calico-ahead');
      addTearDown(() => temp.deleteSync(recursive: true));
      final ahead = File('${temp.path}/meigen-clock.json');
      final root = MemoryDirectory();
      final now = DateTime.utc(2027, 1, 1, 9);
      final clock = FakeClock(now.add(const Duration(days: 365)));
      var model = await meigen(root, clock, ahead);
      final wrong = await model.submit('From the future');
      clock.instant = now;
      expect(model.unlocksAt, now.add(cooldown));
      await model.remove(wrong.id);
      expect(model.eligible, false, reason: 'deleting does not free it');
      await Future<void>.delayed(const Duration(milliseconds: 200));
      model.dispose();

      // Opening calico again does not start the hour over.
      clock.pass(const Duration(minutes: 40));
      model = await meigen(root, clock, ahead);
      expect(model.unlocksAt, now.add(cooldown));
      clock.instant = now.add(cooldown - const Duration(seconds: 1));
      await expectLater(model.submit('Early'), throwsA(isA<LineRefused>()));
      clock.pass(const Duration(seconds: 1));
      final next = await model.submit('On time');
      expect(model.unlocksAt, next.at.add(cooldown));
      // Nor does the date on the line, when it comes.
      clock.instant = wrong.at.add(const Duration(minutes: 5));
      expect(model.eligible, true);
      model.dispose();
    });

    test(
      'setting the clock back and forth does not cut the hour short',
      () async {
        final clock = FakeClock(DateTime.utc(2027, 1, 1, 9));
        final model = await meigen(MemoryDirectory(), clock);
        final line = await model.submit('Now');
        // Two devices are seldom exactly together.
        clock.instant = line.at.subtract(const Duration(seconds: 5));
        expect(model.unlocksAt, line.at.add(cooldown));
        clock.instant = line.at.subtract(const Duration(hours: 3));
        expect(model.eligible, false);
        clock.instant = line.at.add(const Duration(minutes: 5));
        expect(model.eligible, false);
        clock.instant = line.at.add(cooldown);
        expect(model.eligible, true);
        model.dispose();
      },
    );

    test('a damaged conflict copy is left alone and said', () async {
      final temp = Directory.systemTemp.createTempSync('calico-copy');
      addTearDown(() => temp.deleteSync(recursive: true));
      final clock = FakeClock(DateTime.utc(2027));
      final model = MeigenController(
        DataFile(DiskDirectory(temp.path), 'm.md'),
        clock: clock,
      );
      await model.initialize();
      final line = await model.submit('Mine');
      final whole = File('${temp.path}/m.md').readAsStringSync();
      File copy(String name) =>
          File('${temp.path}/m.sync-conflict-20270101-00000$name-ABCDEFG.md');
      copy('1').writeAsBytesSync([0xc4, 0xe3]);
      copy('2').writeAsBytesSync([0, 0, 0]);
      copy('3').writeAsStringSync(
        whole.replaceAll(line.id, 'f' * 32).replaceAll('Mine', 'Theirs'),
      );
      await model.refresh();
      expect(model.error, null);
      expect(model.skipped, contains('sync-conflict'));
      expect(model.document.visible.length, 2);
      expect(copy('1').readAsBytesSync(), [0xc4, 0xe3]);
      expect(copy('2').readAsBytesSync(), [0, 0, 0]);
      expect(copy('3').existsSync(), false);
      copy('1').deleteSync();
      copy('2').deleteSync();
      await model.refresh();
      expect(model.skipped, null);
      model.dispose();
    });

    test('a line nobody can see is refused like an empty one', () {
      for (final bad in ['\u200b', '\u200b \u2060', '\u3000', '\u200e']) {
        expect(() => cleanLine(bad), throwsA(isA<LineRefused>()));
      }
    });
  });

  group('kronoblok', () {
    test('a short tag of family emoji can be saved', () async {
      final journal = Journal(file: DataFile(MemoryDirectory(), 'k.json'));
      await journal.initialize();
      await journal.saveTag(
        ActivityTag(id: 'f', name: '👨‍👩‍👧‍👦' * 3, color: 0xff112233),
      );
      expect(journal.fileError, null);
      journal.dispose();
    });

    test('far dates and the whole day paint and undo', () async {
      final journal = Journal(file: DataFile(MemoryDirectory(), 'k.json'));
      await journal.initialize();
      for (final day in [
        DateTime(1999, 12, 31),
        DateTime(2101),
        DateTime(2028, 2, 29),
      ]) {
        await journal.paint(day, List.generate(48, (i) => i), 'work');
        expect(journal.state.totals(day, 1), {'work': 48});
        await journal.undo();
        expect(journal.state.totals(day, 1), isEmpty);
      }
      journal.dispose();
    });
  });

  group('reminder', () {
    test('a clock set back does not silence it', () async {
      var now = DateTime(2030, 1, 1, 12);
      var shown = 0;
      final model = DesktopReminders(
        notify: (_, _) async => shown++,
        clock: () => now,
      );
      await model.set(60);
      now = DateTime(2027, 1, 1, 12);
      await model.check();
      now = now.add(const Duration(minutes: 61));
      await model.check();
      expect(shown, 1);
      expect(
        (await model.status()).next!.difference(now).inMinutes,
        lessThan(61),
      );
    });

    test('a day asleep gives one reminder', () async {
      var now = DateTime(2027, 1, 1, 12);
      var shown = 0;
      final model = DesktopReminders(
        notify: (_, _) async => shown++,
        clock: () => now,
      );
      await model.set(30);
      now = now.add(const Duration(hours: 25));
      await model.check();
      await model.check();
      expect(shown, 1);
    });
  });

  group('mochalist', () {
    test('a long emoji title is saved or limited before saving', () async {
      final model = MediaController(DataFile(MemoryDirectory(), 'm.json'));
      await model.initialize();
      await model.saveEntry(
        MediaEntry(
          id: 'a',
          title: '👍' * 150,
          description: '',
          tagId: 'book',
          status: MediaStatus.planned,
          createdAt: '2026-01-01T00:00:00.000Z',
          updatedAt: '2026-01-01T00:00:00.000Z',
        ),
      );
      model.dispose();
    });
  });

  group('tasks', () {
    List<String> headings(String source) => [
      for (final row in buildOutline(
        TodoDocument.parse(source),
      ).whereType<OutlineHeading>())
        row.title,
    ];

    test('a list with a slash in its name keeps all its folders', () {
      expect(
        headings(
          'Home/Work\n===One===\n[] a\n===Two===\n[] b\n==Sub==\n[] c\n',
        ),
        ['Home/Work', 'One', 'Two', 'Sub'],
      );
    });

    test('every heading row has an id of its own', () {
      final rows = buildOutline(
        TodoDocument.parse(
          'A\n[] a\n---\nB\n[] b\n---\nA\n[] c\n===X===\n[] d\n',
        ),
      ).whereType<OutlineHeading>();
      expect(rows.map((r) => r.id).toSet().length, rows.length);
    });

    test('deleting a parent does not strand or re-attach its child', () {
      var doc = TodoDocument.parse('L\n[] A\n-> [] B\n');
      var next = TodoDocument.parse(doc.deleteTask(doc.tasks.first));
      expect(next.tasks.single.waiting, false);
      expect(next.warnings, isEmpty);
      doc = TodoDocument.parse('L\n[] X\n[] A\n-> [] B\n-> [] C\n');
      next = TodoDocument.parse(doc.deleteTask(doc.tasks[1]));
      expect(next.tasks[1].parent, null);
      expect(next.tasks[2].parent, next.tasks[1]);
      // In the middle of a chain the next one follows on from the one before.
      next = TodoDocument.parse(doc.deleteTasks([doc.tasks[2]]));
      expect(next.tasks[2].title, 'C');
      expect(next.tasks[2].parent!.title, 'A');
    });

    test('odd characters in a title or note stay in it', () {
      for (final title in [
        'a\u2028b',
        'a\u2029b',
        'a\u0085b',
        '[x] {y} ->',
        '# > =x=',
        '👨‍👩‍👧‍👦' * 500,
      ]) {
        final doc = TodoDocument.parse(
          TodoDocument.parse(
            'L\n',
          ).add(title, null, description: 'one\rtwo\r\n[] three'),
        );
        expect(doc.tasks.length, 1, reason: jsonEncode(title));
        expect(doc.tasks.single.title, title);
        expect(doc.tasks.single.description, 'one\ntwo\n[] three');
        expect(doc.warnings, isEmpty);
      }
    });

    test('a folder name with = is refused, as it is when renaming', () {
      final doc = TodoDocument.parse('L\n===A===\n[] a\n');
      for (final name in ['=x=', 'a=b', '=']) {
        expect(
          () => doc.addCategory(name, parent: doc.groups.last),
          throwsFormatException,
          reason: name,
        );
      }
    });

    test('ticks made while a save is running all count', () async {
      final root = SlowDirectory()..files['t.txt'] = 'L\n[] a\n[] b\n[] c\n';
      final model = TodoController();
      await model.connect(
        WorkspaceTextStore(DataFile(root, 't.txt')),
        remember: false,
      );
      final tasks = model.document.tasks;
      root.gate = Completer();
      final ticks = [for (final task in tasks) model.toggle(task)];
      await Future<void>.delayed(Duration.zero);
      root.gate!.complete();
      await Future.wait(ticks);
      expect(root.files['t.txt'], 'L\n[x] a\n[x] b\n[x] c\n');
      model.dispose();
    });

    test('20,000 tasks parse and lay out in reasonable time', () {
      final source = StringBuffer('L\n');
      for (var i = 0; i < 20000; i++) {
        if (i % 50 == 0) source.write('===F$i===\n');
        source.write(
          '${i % 3 == 1 ? '-> ' : ''}[] Task $i; due 2027-01-01\n  > note\n',
        );
      }
      final watch = Stopwatch()..start();
      final doc = TodoDocument.parse('$source');
      final rows = buildOutline(doc).length;
      final gone = TodoDocument.parse(doc.deleteTasks(doc.tasks.take(5000)));
      expect(watch.elapsed, lessThan(const Duration(seconds: 15)));
      expect(rows, 20401);
      expect(gone.tasks.length, 15000);
    });
  });

  group('on screen', () {
    const family = '👨‍👩‍👧‍👦';

    test('typing stops at what the file can hold, never inside an emoji', () {
      const limit = StoredLength(40);
      TextEditingValue at(String text, [int? cursor]) => TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: cursor ?? text.length),
      );
      expect(limit.formatEditUpdate(at(''), at(family * 5)).text, family * 3);
      // The end of the name is not pushed out by a paste into the middle.
      final middle = limit.formatEditUpdate(
        at('a' * 38, 2),
        at('aa${family * 2}${'a' * 36}', 2 + family.length * 2),
      );
      expect(middle.text, 'a' * 38);
      // An older name that is already too long can still be shortened.
      expect(
        limit.formatEditUpdate(at('b' * 60), at('b' * 59)).text.length,
        59,
      );
    });

    testWidgets('a tag named with 40 emoji is saved', (tester) async {
      final journal = Journal(file: DataFile(MemoryDirectory(), 'k.json'));
      await journal.initialize();
      await tester.pumpWidget(KronoblokApp(journal: journal));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tags').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('New tag'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, family * 40);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(journal.fileError, null);
      expect(journal.state.tags.values.last.name, family * 3);
      await tester.pumpWidget(const SizedBox());
      journal.dispose();
    });

    testWidgets('Kronoblok moves on to today, but not from another day', (
      tester,
    ) async {
      final journal = Journal(file: DataFile(MemoryDirectory(), 'k.json'));
      await journal.initialize();
      var now = DateTime(2027, 3, 1, 23, 50);
      await tester.pumpWidget(
        MaterialApp(
          home: JournalHome(journal: journal, now: () => now),
        ),
      );
      await tester.pumpAndSettle();
      DateTime shown() =>
          (tester.state(find.byType(JournalHome)) as dynamic).day as DateTime;
      Future<void> comeBack() async {
        tester.binding
          ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
          ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
      }

      now = DateTime(2027, 3, 2, 0, 5);
      await tester.pump(const Duration(seconds: 1));
      expect(shown(), DateTime(2027, 3, 1), reason: 'not while in use');
      await comeBack();
      expect(shown(), DateTime(2027, 3, 2));
      await tester.tap(find.byTooltip('Previous day'));
      await tester.pumpAndSettle();
      now = DateTime(2027, 3, 3, 8);
      await comeBack();
      expect(shown(), DateTime(2027, 3, 1), reason: 'opened on purpose');
      await tester.pumpWidget(const SizedBox());
      journal.dispose();
    });

    testWidgets('a date before the calendar begins still opens it', (
      tester,
    ) async {
      DateTime? picked;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DateButton(
              day: DateTime.utc(1650, 3, 4),
              onChanged: (day) => picked = day,
            ),
          ),
        ),
      );
      await tester.tap(find.byType(DateButton));
      await tester.pumpAndSettle();
      expect(tester.takeException(), null);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(picked, DateTime.utc(1800));
    });

    testWidgets('two lists with one name show side by side', (tester) async {
      await tester.runAsync(loadFonts);
      final root = MemoryDirectory()
        ..files['Plain Tasks/tasks.txt'] =
            'Home\n[] a\n---\nWork\n[] b\n---\nHome\n===X===\n[] c\n';
      final workspace = AppWorkspace();
      await workspace.use(root);
      await tester.pumpWidget(ToolboxApp(workspace: workspace));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plain Tasks'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), null);
      expect(find.text('c'), findsOneWidget);
      await tester.longPress(find.text('a'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Move to folder'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), null);
      for (var i = 0; i < 2; i++) {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('Home').last);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      workspace.dispose();
    });
  });
}
