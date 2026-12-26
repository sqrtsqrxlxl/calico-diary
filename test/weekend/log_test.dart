import 'dart:convert';

import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/weekend/events.dart';
import 'package:calico/weekend/identity.dart';
import 'package:calico/weekend/zone.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_clock.dart';

final at = DateTime.utc(2026, 12, 26, 17, 41, 30, 123, 456);

WeekendEvent moved(String id, [DateTime? when]) =>
    WeekendEvent(plainTasks, id, 'Moved', when ?? at);

List<TaskRecord> named(String source) => [
  for (final (i, task) in taskRecords(TodoDocument.parse(source)).indexed)
    task.withId('t$i'),
];

/// The events from editing [before] into [after], with [hint].
List<String> edit(
  String before,
  String after, [
  TaskHint hint = const TaskHint(),
]) {
  final old = named(before), next = taskRecords(TodoDocument.parse(after));
  final match = matchTasks(old, next, hint);
  return [
    for (final event in taskEvents(old, [
      for (final (i, task) in next.indexed)
        task.withId(match[i] == null ? 'new$i' : old[match[i]!].id),
    ], at))
      '${event.id} ${event.action}${event.hasValue ? ' ${event.value}' : ''}',
  ];
}

void main() {
  group('events', () {
    test('keep every digit of the time and exactly the agreed fields', () {
      final event = WeekendEvent(plainTasks, 'a', 'PriorityChanged', at, 5);
      expect(jsonDecode(jsonEncode(event)), {
        'app': 'PlainTasks',
        'id': 'a',
        'action': 'PriorityChanged',
        'atUtc': '2026-12-26T17:41:30.123456Z',
        'value': 5,
      });
      expect(
        fullStamp(DateTime.utc(2026, 12, 26)),
        '2026-12-26T00:00:00.000000Z',
      );
      expect(decodeEvents(encodeEvents([event])).single.tuple, event.tuple);
    });

    test('that are not in the agreed form are refused', () {
      Map<String, Object?> row([Map<String, Object?> more = const {}]) => {
        ...jsonDecode(jsonEncode(moved('a'))) as Map<String, dynamic>,
        ...more,
      };
      decodeEvents(jsonEncode([row()]));
      for (final wrong in [
        row({'value': 1}),
        row({'title': 'x'}),
        row({'action': 'PriorityChanged'}),
        row({'action': 'Exploded'}),
        row({'app': 'Tally'}),
        row({'atUtc': '2026-12-26T17:41:30'}),
        row({'id': ''}),
      ]) {
        expect(() => decodeEvents(jsonEncode([wrong])), throwsFormatException);
      }
    });

    test('merge the same whatever the order, and only once', () {
      final a = [moved('x'), moved('x'), moved('y')];
      final b = [moved('x'), moved('z')];
      String ids(List<List<WeekendEvent>> replicas) =>
          mergeEvents(replicas).map((e) => e.id).join();
      expect(ids([a, b]), 'xxyz');
      expect(ids([b, a]), 'xxyz');
      expect(ids([a, b, a, b]), 'xxyz');
    });

    test('a cleared value is not the same as another action', () {
      final cleared = WeekendEvent(mochaList, 'a', 'RatingChanged', at, null);
      expect(jsonEncode(cleared), contains('"value":null'));
      expect(
        mergeEvents([
          [cleared],
          [WeekendEvent(mochaList, 'a', 'RatingChanged', at, 0.5)],
        ]),
        hasLength(2),
      );
    });

    test('go in the month they fall in by UTC', () {
      expect(shardOf(DateTime.parse('2027-01-01T00:30:00+01:00')), '2026-12');
    });
  });

  group('tasks', () {
    const home = 'Home\n\n[] milk\n[] bread\n\n---\n\nWork\n\n[] report\n';

    test('a rename, a tick, stars and a move are each one event', () {
      expect(edit(home, home.replaceFirst('milk', 'oat milk')), ['t0 Renamed']);
      expect(edit(home, home.replaceFirst('[] milk', '[x] milk')), [
        't0 Completed',
      ]);
      expect(edit(home.replaceFirst('[] milk', '[x] milk'), home), [
        't0 Reopened',
      ]);
      expect(edit(home, home.replaceFirst('milk', 'milk; ***')), [
        't0 PriorityChanged 3',
      ]);
      expect(
        edit(home, 'Home\n\n[] bread\n\n---\n\nWork\n\n[] report\n[] milk\n'),
        ['t0 Moved'],
      );
    });

    test('a due date is written as an instant, and null when cleared', () {
      final dated = home.replaceFirst('milk', 'milk; due 2027-01-02');
      expect(edit(home, dated).single, startsWith('t0 Rescheduled 2027-01-0'));
      expect(edit(dated, home), ['t0 Rescheduled null']);
    });

    test('reordering, notes, and renaming a list are nothing', () {
      expect(edit(home, home), isEmpty);
      expect(
        edit(home, 'Home\n\n[] bread\n[] milk\n\n---\n\nWork\n\n[] report\n'),
        isEmpty,
      );
      expect(edit(home, home.replaceFirst('Home', 'House')), isEmpty);
      expect(
        edit(home, 'New\n\n---\n\n$home'),
        isEmpty,
        reason: 'a list put in front moves nothing',
      );
    });

    test('adding and deleting', () {
      expect(edit(home, home.replaceFirst('[] bread', '[] bread\n[] eggs')), [
        'new2 Created',
      ]);
      expect(edit(home, home.replaceFirst('[] bread\n', '')), ['t1 Deleted']);
      expect(
        edit(home, home.replaceFirst('milk', 'zebra')),
        ['new0 Created', 't0 Deleted'],
        reason: 'a line rewritten beyond recognition is another task',
      );
    });

    test('twins keep their own history', () {
      const twins = 'Home\n\n[] milk\n[] milk\n';
      expect(edit(twins, 'Home\n\n[] milk\n', const TaskHint(removed: {0})), [
        't0 Deleted',
      ]);
      expect(
        edit(
          'Home\n\n[] tea\n[] milk\n',
          twins,
          const TaskHint(edited: 0, sameOrder: true),
        ),
        ['t0 Renamed'],
      );
    });

    test('renamed and moved in one edit', () {
      expect(
        edit(
          home,
          'Home\n\n[] bread\n\n---\n\nWork\n\n[] report\n[] zebra\n',
          const TaskHint(edited: 0),
        ),
        ['t0 Moved', 't0 Renamed'],
      );
    });
  });

  group('titles', () {
    const was = MediaRecord('a', 'Dune', 'book', 'wishlist', null);
    test('each change is its own event', () {
      List<String> to(MediaRecord next) => [
        for (final e in mediaEvents([was], [next], at)) e.action,
      ];
      expect(to(was), isEmpty);
      expect(to(const MediaRecord('a', 'Dune', 'film', 'finished', 4)), [
        'Moved',
        'StatusChanged',
        'RatingChanged',
      ]);
      expect(mediaEvents([was], const [], at).map((e) => e.action), [
        'Deleted',
      ]);
      expect(mediaEvents(const [], [was], at).single.value, 'wishlist');
    });
  });

  group('weeks', () {
    final zone = ReportingZone('Europe/London');
    test('run Monday to Monday through a change of clocks', () {
      final week = Week.of(DateTime.utc(2027, 3, 28, 22, 59), zone);
      expect(week.monday, DateTime.utc(2027, 3, 22));
      expect(week.end, DateTime.utc(2027, 3, 28, 23));
      expect(week.end.difference(week.start), const Duration(hours: 167));
      expect(Week.of(week.end, zone).monday, DateTime.utc(2027, 3, 29));
      expect(week.contains(week.end), isFalse);
      final autumn = Week.of(DateTime.utc(2027, 10, 31, 12), zone);
      expect(autumn.end.difference(autumn.start), const Duration(hours: 169));
    });

    test('the zone is recognised by the clock', () {
      final now = DateTime.utc(2027, 6);
      expect(ReportingZone.device(now, (_) => Duration.zero).name, isNotEmpty);
      expect(
        ReportingZone.device(now, (at) => zone.offset(at)).name,
        'Europe/London',
      );
      expect(
        zone.offset(DateTime.utc(2027, 3, 28, 1)),
        london(DateTime.utc(2027, 3, 28, 1)),
      );
      expect(
        ReportingZone.device(now, (_) => const Duration(hours: 9)).name,
        'Asia/Tokyo',
      );
    });
  });
}
