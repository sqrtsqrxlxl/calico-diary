import 'package:calico/apps/daymark/controller.dart';
import 'package:calico/apps/daymark/model.dart';
import 'package:calico/apps/daymark/view.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/apps/plain_tasks/task_editor.dart';
import 'package:calico/storage.dart';
import 'package:calico/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_clock.dart';
import 'support/memory_directory.dart';

Duration Function(DateTime) ahead(int hours) =>
    (_) => Duration(hours: hours);

void main() {
  group('a deadline stays in the time zone it was set in', () {
    const tokyo = '2026-12-11 00:00:00 GMT+9:00';
    final clock = FakeClock(DateTime.utc(2026, 12, 9, 12), offset: ahead(9));

    test('there and after flying home', () {
      expect(taskDateLabel(tokyo, clock: clock), 'Fri 11 Dec');
      clock.offset = ahead(0);
      expect(taskDateLabel(tokyo, clock: clock), 'Fri 11 Dec, UTC+9');
      expect(parseTaskDate(tokyo), DateTime.utc(2026, 12, 10, 15));
    });

    test('Today is counted where it was set', () {
      // 15:30 UTC on the 9th is already the 10th in Tokyo.
      clock
        ..offset = ahead(0)
        ..instant = DateTime.utc(2026, 12, 9, 15, 30);
      expect(taskDateLabel(tokyo, clock: clock), 'Tomorrow, UTC+9');
    });

    test('quarter-hour zones, and dates with no zone', () {
      expect(taskOffset('2026-12-11 09:00:00 GMT+5:45'), 345);
      expect(taskOffset('2026-12-11 09:00:00 GMT-3:30'), -210);
      expect(taskOffset('2026-12-11 09:00:00'), null);
      expect(taskDateLabel('someday', clock: clock), 'someday');
    });
  });

  group('Daymark', () {
    Future<DaymarkController> open(
      FakeClock clock,
      MemoryDirectory root,
    ) async {
      final model = DaymarkController(
        DataFile(root, 'Daymark/daymark.json'),
        clock: clock,
      );
      await model.initialize();
      return model;
    }

    Daymark tracker() => Daymark(
      id: 't',
      title: 'Plants',
      createdAt: '2026-12-01T00:00:00.000Z',
      resettable: true,
    );

    test('a reset keeps its day and its time after a journey', () async {
      final root = MemoryDirectory();
      // 08:00 on the 27th in Tokyo.
      final clock = FakeClock(DateTime.utc(2026, 12, 26, 23), offset: ahead(9));
      var model = await open(clock, root);
      await model.save(tracker());
      await model.reset('t');
      // Two hours later in London it is only the 27th at 01:00; in Honolulu
      // it is still the 26th.
      clock
        ..pass(const Duration(hours: 2))
        ..offset = ahead(-10);
      model.dispose();
      model = await open(clock, root);
      final entry = model.document.find('t')!;
      expect(entry.latest!.offset, 540);
      expect(entry.latest!.wall(clock), DateTime.utc(2026, 12, 27, 8));
      expect(entry.date, DateTime.utc(2026, 12, 27));
      expect(entry.count(clock).text, 'Today', reason: 'not "tomorrow"');
      expect(entry.count(clock, CountUnit.hours).text, startsWith('2 hours'));
      model.dispose();
    });

    test('records from before, or with a broken zone, still open', () {
      Occurrence read(Object? offset) => Occurrence.fromJson({
        'id': 'x',
        'at': '2026-12-26T23:00:00.000Z',
        'timed': true,
        'offset': ?offset,
      });
      final clock = FakeClock(DateTime.utc(2026, 12, 27), offset: ahead(9));
      expect(read(null).wall(clock), DateTime.utc(2026, 12, 27, 8));
      expect(read('soon').offset, null);
      expect(read(99999).offset, null);
      expect(read(null).toJson().containsKey('offset'), false);
    });

    testWidgets('the time zone is chosen with the time', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final clock = FakeClock(DateTime.utc(2026, 12, 26, 20));
      final model = await open(clock, MemoryDirectory());
      await model.save(tracker());
      await model.reset('t');
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          locale: language.locale,
          supportedLocales: toolboxLocales,
          localizationsDelegates: toolboxLocalizations,
          home: DaymarkHome(
            controller: model,
            onApps: () {},
            onDataFolder: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plants'));
      await tester.pumpAndSettle();
      final id = model.document.find('t')!.latest!.id;
      final row = find.byKey(ValueKey('record-$id'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('record-zone')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('travel-search')),
        'delhi',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delhi'));
      await tester.pumpAndSettle();
      expect(find.text('Delhi, UTC+5:30'), findsOneWidget);
      await tester.tap(find.text(tr.commonSave));
      await tester.pumpAndSettle();
      final record = model.document.find('t')!.latest!;
      // The same 20:00, now read as Delhi's.
      expect(record.offset, 330);
      expect(record.at, DateTime.utc(2026, 12, 26, 14, 30));
      expect(find.text('UTC+5:30'), findsOneWidget);
      expect(find.text('20:00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    });
  });
}
