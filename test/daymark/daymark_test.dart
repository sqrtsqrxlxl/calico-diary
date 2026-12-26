import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:calico/apps/daymark/controller.dart';
import 'package:calico/apps/daymark/model.dart';
import 'package:calico/calendar.dart';
import 'package:calico/portable.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fake_clock.dart';
import '../support/memory_directory.dart';

DateTime day(String text) => parseDay(text);

Daymark dated(
  String date, {
  String id = 'a',
  bool first = false,
  Repeat repeat = Repeat.none,
  Afterwards afterwards = Afterwards.count,
}) => Daymark(
  id: id,
  title: 'Event',
  createdAt: '2026-12-01T00:00:00.000Z',
  date: day(date),
  countFirstDay: first,
  repeat: repeat,
  afterwards: afterwards,
);

Daymark tracker(List<String> times, {String id = 't'}) => Daymark(
  id: id,
  title: 'Sheets',
  createdAt: '2026-12-01T00:00:00.000Z',
  resettable: true,
  records: [
    for (final (i, at) in times.indexed)
      Occurrence(id: 'r$i', at: DateTime.parse(at)),
  ],
);

Future<DaymarkController> open(MemoryDirectory root, FakeClock clock) async {
  final model = DaymarkController(
    DataFile(root, 'Daymark/daymark.json'),
    clock: clock,
  );
  await model.initialize();
  return model;
}

void main() {
  test('counts match the examples shared with the Android widget', () {
    final cases =
        jsonDecode(
              File('test/fixtures/daymark_counts.json').readAsStringSync(),
            )['cases']
            as List;
    for (final row in cases) {
      final fields = Map<String, dynamic>.from(row['entry'] as Map);
      final entry = Daymark.fromJson({
        'id': 'x',
        'title': 'x',
        'createdAt': '2026-01-01T00:00:00.000Z',
        ...fields,
        if (fields['records'] case final List records)
          'records': [
            for (final (i, at) in records.indexed) {'id': '$i', 'at': at},
          ],
      });
      final clock = FakeClock(DateTime.parse('${row['today']}T12:00:00.000Z'));
      final archived = row['archived'] == true;
      expect(entry.isArchived(clock.today()), archived, reason: '$row');
      if (!archived) {
        final unit = CountUnit.parse(row['unit']);
        expect(entry.count(clock, unit).text, row['text'], reason: '$row');
        final span = entry.span(clock), blocks = entry.blocks(clock);
        if (row['span'] case final List ends) {
          expect([span!.from, span.to], [for (final end in ends) day('$end')]);
        }
        if (row['blocks'] case final List full) {
          expect([blocks.filled, blocks.total], full, reason: '$row');
        }
      }
    }
  });

  test('midnight moves the count by one on 23- and 25-hour days', () {
    final event = dated('2027-04-10');
    final autumn = dated('2027-11-10');
    int left(Daymark entry, DateTime utc) =>
        entry.offset(FakeClock(utc, offset: london))!;
    // Clocks go forward at 01:00 UTC on 28 March: that day is 23 hours long.
    expect(left(event, DateTime.utc(2027, 3, 27, 23, 59, 59)), 14);
    expect(left(event, DateTime.utc(2027, 3, 28)), 13);
    expect(left(event, DateTime.utc(2027, 3, 28, 22, 59, 59)), 13);
    expect(left(event, DateTime.utc(2027, 3, 28, 23)), 12);
    // And back on 31 October, which lasts 25 hours.
    expect(left(autumn, DateTime.utc(2027, 10, 30, 22, 59, 59)), 11);
    expect(left(autumn, DateTime.utc(2027, 10, 30, 23)), 10);
    expect(left(autumn, DateTime.utc(2027, 10, 31, 23, 59, 59)), 10);
    expect(left(autumn, DateTime.utc(2027, 11, 1)), 9);
  });

  test('a date stays on its day when the user travels', () {
    final event = dated('2027-01-04');
    final instant = DateTime.utc(2026, 12, 26, 20);
    expect(event.offset(FakeClock(instant)), 9);
    final tokyo = FakeClock(instant, offset: (_) => const Duration(hours: 9));
    expect(tokyo.today(), day('2026-12-27'));
    expect(event.offset(tokyo), 8);
    expect(event.occurrence(tokyo.today()), day('2027-01-04'));
  });

  test('a series from the 31st uses month ends and returns to the 31st', () {
    final series = dated('2027-01-31', repeat: Repeat.monthly);
    expect(
      [
        for (final today in [
          '2027-01-31',
          '2027-02-01',
          '2027-03-01',
          '2027-04-01',
          '2028-02-01',
        ])
          series.occurrence(day(today)),
      ],
      [
        for (final next in [
          '2027-01-31',
          '2027-02-28',
          '2027-03-31',
          '2027-04-30',
          '2028-02-29',
        ])
          day(next),
      ],
    );
    final leap = dated('2024-02-29', repeat: Repeat.yearly);
    expect(leap.occurrence(day('2027-01-01')), day('2027-02-28'));
    expect(leap.occurrence(day('2027-03-01')), day('2028-02-29'));
    // Decades later, straight to the right one.
    expect(leap.occurrence(day('2099-06-01')), day('2100-02-28'));
  });

  test('milestones follow the Count the first day switch', () {
    final off = dated('2026-01-01'), on = dated('2026-01-01', first: true);
    expect(off.nextMilestone(day('2026-01-01')), (
      days: 100,
      date: day('2026-04-11'),
    ));
    // Day 100 is the start date plus 99 days.
    expect(on.nextMilestone(day('2026-01-01')), (
      days: 100,
      date: day('2026-04-10'),
    ));
    expect(off.milestoneToday(day('2026-04-10')), null);
    expect(off.milestoneToday(day('2026-04-11')), 100);
    expect(
      off.count(FakeClock(DateTime.utc(2026, 4, 11))).text,
      '100 days since',
    );
    expect(on.milestoneToday(day('2026-04-10')), 100);
    expect(on.count(FakeClock(DateTime.utc(2026, 4, 10))).text, 'Day 100');
    expect(on.milestoneToday(day('2026-04-11')), null);
    expect(off.nextMilestone(day('2026-04-11'))!.days, 200);
    expect(off.nextMilestone(day('2028-01-01'))!.days, 1000);
    expect(off.milestoneToday(addDays(day('2026-01-01'), 1000)), 1000);
    expect(off.nextMilestone(addDays(day('2026-01-01'), 1000))!.days, 2000);
    // Only count-ups have them.
    expect(dated('2027-01-01').nextMilestone(day('2026-01-01')), null);
    expect(
      dated(
        '2026-01-01',
        repeat: Repeat.yearly,
      ).nextMilestone(day('2026-05-01')),
      null,
    );
  });

  test('intervals leave out the unfinished one and keep hours', () {
    final all = tracker([
      '2026-12-11T09:00:00.000Z',
      '2026-12-01T09:00:00.000Z',
      '2026-12-04T09:00:00.000Z',
    ]);
    expect(intervals(all.records), (
      average: const Duration(days: 5),
      longest: const Duration(days: 7),
    ));
    expect(intervals(all.records.where((r) => r.at.day != 11)), (
      average: const Duration(days: 3),
      longest: const Duration(days: 3),
    ));
    expect(intervals(all.records.take(1)), null);
    expect(intervals([]), null);
    final hours = intervals(
      tracker([
        '2026-12-01T09:00:00.000Z',
        '2026-12-02T15:00:00.000Z',
        '2026-12-02T15:30:00.000Z',
      ]).records,
    )!;
    expect(durationLabel(hours.average), '15 h 15 min');
    expect(durationLabel(hours.longest), '1 d 6 h');
    expect(durationLabel(const Duration(days: 5)), '5 days');
  });

  test('recording, a repeated tap, undo and corrections', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
    final model = await open(root, clock);
    await model.save(tracker([]));
    Daymark now() => model.document.entries.single;
    expect(now().count(clock).text, 'No record yet');

    // A double tap is one occurrence, wherever the two land.
    final taps = [model.reset('t'), model.reset('t')];
    expect(await Future.wait(taps), [true, false]);
    expect(now().records.length, 1);
    clock.pass(const Duration(hours: 3));
    await model.reset('t');
    expect(now().records.length, 2);
    expect(now().count(clock).text, 'Today');
    await model.undo();
    expect(now().records.single.at, DateTime.utc(2026, 12, 26, 9));
    await model.undo();
    expect(now().count(clock).text, 'No record yet');

    await model.save(
      tracker([
        '2026-12-01T09:00:00.000Z',
        '2026-12-04T09:00:00.000Z',
        '2026-12-11T09:00:00.000Z',
      ], id: 'u'),
    );
    Daymark u() => model.document.find('u')!;
    expect(u().count(clock).text, '15 days since');
    await model.removeRecord('u', u().latest!);
    expect(u().count(clock).text, '22 days since');
    expect(intervals(u().records)!.longest, const Duration(days: 3));
    await model.undo();
    expect(intervals(u().records)!.average, const Duration(days: 5));
    await model.correctRecord('u', u().latest!, DateTime.utc(2026, 12, 20, 9));
    expect(u().count(clock).text, '6 days since');
    expect(
      () => model.correctRecord('u', u().latest!, DateTime.utc(2027)),
      throwsFormatException,
    );
    model.dispose();
  });

  test('archive, restore, delete and a restart after months', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
    final model = await open(root, clock);
    await model.save(dated('2026-12-26', afterwards: Afterwards.archive));
    await model.save(dated('2027-01-31', id: 'm', repeat: Repeat.monthly));
    expect(model.active().length, 2);
    final before = root.files['Daymark/daymark.json'];
    model.dispose();

    clock.instant = DateTime.utc(2027, 8, 14, 9);
    final later = await open(root, clock);
    // Worked out, not written: no occurrences pile up in the file.
    expect(root.files['Daymark/daymark.json'], before);
    expect(later.archive().single.id, 'a');
    expect(later.active().single.count(clock).text, '17 days until');

    await later.setArchived('a', false);
    expect(later.archive(), isEmpty);
    expect(later.document.find('a')!.count(clock).text, '231 days since');
    await later.undo();
    expect(later.archive().single.id, 'a');
    await later.setArchived('m', true);
    expect(later.active(), isEmpty);
    await later.remove('m');
    expect(later.document.find('m'), null);
    await later.undo();
    expect(later.document.find('m')!.archived, true);
    later.dispose();
  });

  test(
    'a change synced in a moment earlier is kept, not overwritten',
    () async {
      final root = MemoryDirectory();
      final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
      final phone = await open(root, clock);
      await phone.save(tracker([]));
      final pc = await open(root, clock);
      await pc.save(dated('2027-01-04'));
      await phone.reset('t');
      expect(phone.document.entries.length, 2);
      await pc.refresh();
      expect(pc.document.find('t')!.records.length, 1);
      phone.dispose();
      pc.dispose();
    },
  );

  test('a failed save says so and leaves the document alone', () async {
    final root = MemoryDirectory();
    final model = await open(root, FakeClock(DateTime.utc(2026, 12, 26)));
    root.writeBlocked = true;
    await expectLater(model.save(dated('2027-01-04')), throwsStateError);
    expect(model.document.entries, isEmpty);
    expect(model.canUndo, false);
    root.writeBlocked = false;
    await model.save(dated('2027-01-04'));
    expect(model.error, null);
    model.dispose();
  });

  test(
    'unknown fields survive an edit; unreadable files are untouched',
    () async {
      final root = MemoryDirectory();
      final value = jsonDecode(
        DaymarkDocument(entries: [dated('2027-01-04')]).encode(),
      );
      value['later'] = 1;
      value['entries'][0]['place'] = 'Kobe';
      root.files['Daymark/daymark.json'] = jsonEncode(value);
      final clock = FakeClock(DateTime.utc(2026, 12, 26));
      final model = await open(root, clock);
      await model.setArchived('a', true);
      final saved = jsonDecode(root.files['Daymark/daymark.json']!);
      expect(saved['later'], 1);
      expect(saved['entries'][0]['place'], 'Kobe');
      model.dispose();

      for (final broken in [
        '{',
        jsonEncode({...saved, 'schema': 3}),
        jsonEncode({
          ...saved,
          'entries': [
            {...saved['entries'][0], 'date': '2027-02-30'},
          ],
        }),
      ]) {
        root.files['Daymark/daymark.json'] = broken;
        await expectLater(open(root, clock), throwsFormatException);
        expect(root.files['Daymark/daymark.json'], broken);
      }
    },
  );

  test('pictures are copied beside the file and tidied when unused', () async {
    final root = MemoryDirectory();
    final model = await open(root, FakeClock(DateTime.utc(2026, 12, 26)));
    final picked = PickedImage.check(
      Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]),
    );
    expect(
      () => PickedImage.check(Uint8List.fromList(utf8.encode('hello'))),
      throwsFormatException,
    );
    final kept = await model.importImage(picked);
    final unused = await model.importImage(picked);
    expect(kept, matches(r'^images/[a-f0-9]{32}\.jpg$'));
    expect(root.pictures.keys, contains('Daymark/$kept'));
    await model.save(
      Daymark.fromJson({...dated('2027-01-04').toJson(), 'image': kept}),
    );
    await model.remove('a');
    // Undo can still bring it back whole.
    await model.undo();
    await model.tidyImages();
    expect(root.pictures.keys, ['Daymark/$kept']);
    expect(await model.image(unused), isNotNull);

    // A lost picture costs the picture, never the entry.
    root.pictures.clear();
    final reopened = await open(root, FakeClock(DateTime.utc(2026, 12, 26)));
    expect(await reopened.image(kept), null);
    expect(reopened.document.entries.single.title, 'Event');
    model.dispose();
    reopened.dispose();
  });

  test('a file from 0.2.7 opens as it is and works with Reset', () async {
    final root = MemoryDirectory();
    root.files['Daymark/daymark.json'] = jsonEncode({
      'schema': 1,
      'app': 'daymark',
      'revision': 'x',
      'entries': [
        {
          'id': 'd',
          'kind': 'date',
          'title': 'Exam',
          'emoji': '',
          'color': null,
          'image': null,
          'archived': false,
          'createdAt': '2026-12-01T00:00:00.000Z',
          'date': '2027-01-04',
          'countFirstDay': false,
          'repeat': 'none',
          'afterwards': 'archive',
        },
        {
          'id': 't',
          'kind': 'last',
          'title': 'Sheets',
          'createdAt': '2026-12-01T00:00:00.000Z',
          'records': [
            {'id': 'r', 'at': '2026-12-14T09:00:00.000Z'},
          ],
        },
        {
          'id': 'n',
          'kind': 'last',
          'title': 'Kettle',
          'createdAt': '2026-12-01T00:00:00.000Z',
          'records': [],
        },
      ],
    });
    final before = root.files['Daymark/daymark.json'];
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
    final model = await open(root, clock);
    expect(root.files['Daymark/daymark.json'], before);
    String text(String id) => model.document.find(id)!.count(clock).text;
    expect(
      [text('d'), text('t'), text('n')],
      ['9 days until', '12 days since', 'No record yet'],
    );
    // Saved again without a change: nothing is recorded by that.
    final sheets = model.document.find('t')!;
    await model.save(sheets.copyWith(date: () => sheets.day(clock)));
    expect(model.document.find('t')!.records.length, 1);
    await model.reset('t');
    expect(text('t'), 'Today');
    expect(model.document.find('t')!.records.length, 2);
    await model.undo();
    expect(text('t'), '12 days since');
    await model.reset('n');
    expect(text('n'), 'Today');
    await model.undo();
    expect(text('n'), 'No record yet');
    model.dispose();
  });

  test('the date of something resettable is when it was last done', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
    final model = await open(root, clock);
    Daymark entry(String? date) => Daymark(
      id: 'a',
      title: 'Sheets',
      createdAt: '2026-12-01T00:00:00.000Z',
      resettable: true,
      date: date == null ? null : day(date),
    );
    Daymark now() => model.document.entries.single;
    await model.save(entry('2026-12-16'));
    expect(now().records.single.timed, false);
    expect(now().count(clock).text, '10 days since');
    // Another date is a correction, not one more time.
    await model.save(now().copyWith(date: () => day('2026-12-18')));
    expect(now().records.length, 1);
    expect(now().count(clock).text, '8 days since');
    await model.undo();
    expect(now().count(clock).text, '10 days since');
    await model.reset('a');
    expect(now().records.length, 2);
    expect(intervals(now().records)!.average, const Duration(days: 10));
    // Taking the reset out of the history takes the count back.
    await model.removeRecord('a', now().latest!);
    expect(now().count(clock).text, '10 days since');
    // Still to come: nothing has been done yet.
    await model.save(now().copyWith(date: () => day('2027-01-02')));
    expect(now().records.length, 1);
    expect(now().count(clock).text, '7 days until');
    model.dispose();
  });

  test('seconds, minutes and hours follow the clock', () {
    final event = dated('2026-12-27');
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 21, 58, 30));
    String text(Daymark entry, CountUnit unit) => entry.count(clock, unit).text;
    expect(text(event, CountUnit.seconds), '7,290 seconds until');
    expect(text(event, CountUnit.minutes), '122 minutes until');
    expect(text(event, CountUnit.hours), '3 hours until');
    final last = tracker(['2026-12-26T20:58:00.000Z']);
    expect(text(last, CountUnit.hours), '1 hour since');
    expect(text(last, CountUnit.seconds), '3,630 seconds since');
    expect(text(dated('2026-12-26'), CountUnit.seconds), 'Today');
    // The day the clocks go forward is an hour shorter.
    final spring = FakeClock(DateTime.utc(2027, 3, 28), offset: london);
    expect(
      dated('2027-03-29').count(spring, CountUnit.hours).text,
      '23 hours until',
    );
    expect(event.progress(clock), closeTo(.9964, .001));
  });

  test('repeats read as they would be said', () {
    String label(Repeat repeat, int every, [Set<int> days = const {}]) =>
        Daymark(
          id: 'a',
          title: 'a',
          createdAt: '2026-12-01T00:00:00.000Z',
          date: day('2026-12-27'),
          repeat: repeat,
          every: every,
          weekdays: days,
        ).repeatLabel;
    expect(label(Repeat.weekly, 1), 'Every Sunday');
    expect(
      label(Repeat.weekly, 2, {5, 1}),
      'Every 2 weeks on Monday and Friday',
    );
    expect(label(Repeat.daily, 1), 'Every day');
    expect(label(Repeat.monthly, 3), 'Every 3 months');
  });

  test('the unit and every new field are kept in the file', () async {
    final root = MemoryDirectory();
    final clock = FakeClock(DateTime.utc(2026, 12, 26, 9));
    final model = await open(root, clock);
    await model.save(
      Daymark(
        id: 'a',
        title: 'Swim',
        note: 'Bring goggles',
        createdAt: '2026-12-01T00:00:00.000Z',
        date: day('2026-12-26'),
        repeat: Repeat.weekly,
        every: 2,
        weekdays: {7, 3},
        style: CountStyle.blocks,
      ),
    );
    await model.setUnit(CountUnit.weeks);
    model.dispose();
    final again = await open(root, clock);
    final entry = again.document.entries.single;
    expect(again.document.unit, CountUnit.weeks);
    expect(entry.note, 'Bring goggles');
    expect((entry.every, entry.style), (2, CountStyle.blocks));
    expect(entry.weekdays, {3, 7});
    again.dispose();
  });
}
