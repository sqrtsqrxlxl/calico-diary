import 'dart:io';

import 'package:calico/apps/daymark/model.dart';
import 'package:calico/apps/media_log/model.dart';
import 'package:calico/apps/meigen/model.dart';
import 'package:calico/apps/tally/decimal.dart';
import 'package:calico/apps/tally/model.dart';
import 'package:calico/calendar.dart';
import 'package:calico/model.dart' show ActivityTag, slotKey;
import 'package:calico/weekend/edition.dart';
import 'package:calico/weekend/events.dart';
import 'package:calico/weekend/identity.dart';
import 'package:calico/weekend/issue.dart';
import 'package:calico/weekend/pack.dart';
import 'package:calico/weekend/rules.dart';
import 'package:calico/weekend/scoring.dart';
import 'package:calico/weekend/zone.dart';
import 'package:flutter_test/flutter_test.dart';

final zone = ReportingZone('Europe/London');
final monday = DateTime.utc(2026, 12, 21);
final week = Week(monday, zone);
final pack = CopyPack.decode(
  File('assets/weekend/weekend-update.en-GB.json').readAsStringSync(),
);

/// An instant in the week: day 0 is Monday. London keeps UTC in December.
DateTime on(int day, [int hour = 12, int minute = 0, int second = 0]) =>
    DateTime.utc(2026, 12, 21 + day, hour, minute, second);

Facts facts({
  Week? of,
  DateTime? from,
  List<WeekendEvent> events = const [],
  List<Gap> gaps = const [],
  List<Issue> archive = const [],
  List<TaskRecord>? tasks,
  List<MediaEntry>? media,
  Map<String, ActivityTag>? tags,
  Map<String, String> slots = const {},
  String? sleep,
  DaymarkDocument? daymark,
  TallyDocument? tally,
  MeigenDocument? meigen,
  bool quotes = true,
  Set<String> conflicted = const {},
}) => Facts(
  week: of ?? week,
  coveredFrom: from ?? DateTime.utc(2026),
  history: History(events, gaps),
  archive: Archive(archive),
  tasks: tasks,
  media: media,
  tags: tags,
  slots: slots,
  sleepTag: sleep,
  daymark: daymark,
  tally: tally,
  meigen: meigen,
  quotes: quotes,
  conflicted: conflicted,
);

Issue write(Facts facts, {List<String>? trace}) => writeIssue(
  facts,
  pack,
  facts.week.end,
  trace: (rule, subject, outcome) => trace?.add('$rule $outcome'),
);

List<String> printed(Facts facts) => [
  for (final story in write(facts).stories) story.cut,
];

/// An issue of an earlier week, with whatever a test needs in it.
Issue past(
  int weeksAgo, {
  Map<String, double?> measures = const {},
  List<Story> stories = const [],
  List<Qualified> qualified = const [],
  bool observed = true,
}) => Issue(
  monday: addDays(monday, -7 * weeksAgo),
  zone: zone.name,
  publishedAt: addDays(monday, 7 - 7 * weeksAgo),
  stories: stories,
  observed: observed,
  measures: measures,
  qualified: qualified,
);

Story story(String rule, String subject, {String evidence = 'old'}) => Story(
  rule: rule,
  subject: subject,
  cut: rule,
  variant: '$rule.1',
  text: '',
  evidence: evidence,
);

TaskRecord task(String id, {bool done = false, int stars = 0}) => TaskRecord(
  id: id,
  label: 'Home',
  place: '0',
  title: 'Task $id',
  done: done,
  stars: stars,
);
WeekendEvent event(String id, String action, DateTime at, [Object? value]) =>
    WeekendEvent(plainTasks, id, action, at, value);
List<WeekendEvent> moves(String id, int count) => [
  for (var i = 0; i < count; i++) event(id, 'Moved', on(1, 9 + i)),
];

MediaEntry title(
  String id, {
  double? rating,
  MediaStatus status = MediaStatus.finished,
  DateTime? at,
}) => MediaEntry(
  id: id,
  title: 'Title $id',
  description: '',
  tagId: 'book',
  status: status,
  rating: rating,
  createdAt: (at ?? DateTime.utc(2026, 2)).toIso8601String(),
  updatedAt: (at ?? DateTime.utc(2026, 2)).toIso8601String(),
);

TallyDocument tally(List<(DateTime, String)> changes) => TallyDocument(
  counters: [
    Counter(
      id: 'c',
      name: 'Coffee',
      createdAt: '2026-01-01T00:00:00.000Z',
      step: Decimal.one,
      changes: [
        for (final (i, (at, amount)) in changes.indexed)
          TallyChange(id: 'c$i', at: at, amount: Decimal.parse(amount)),
      ],
    ),
  ],
);

MeigenDocument lines(List<(DateTime, String)> said) => MeigenDocument(
  lines: [
    for (final (i, (at, text)) in said.indexed)
      MeigenLine(id: 'm$i', at: at, written: writtenStamp(at, at), text: text),
  ],
);

Daymark date(
  String id,
  DateTime day, {
  bool inclusive = false,
  bool resettable = false,
  List<DateTime> records = const [],
}) => Daymark(
  id: id,
  title: 'Date $id',
  createdAt: '2026-01-01T00:00:00.000Z',
  date: day,
  countFirstDay: inclusive,
  resettable: resettable,
  records: [
    for (final at in records)
      Occurrence(id: '$id-${at.toIso8601String()}', at: at),
  ],
);

void main() {
  group('the copy', () {
    test('has a set for every rule, and quiet lines', () {
      for (final rule in rules.keys) {
        expect(pack.sets[rule], isNotNull, reason: rule);
      }
      expect(pack.sets['quiet'], isNotEmpty);
    });

    test('with an unknown gap, key or set is refused', () {
      final source = File(
        'assets/weekend/weekend-update.en-GB.json',
      ).readAsStringSync();
      for (final (from, to) in [
        ('{title} moved', '{title} {who} moved'),
        ('"task_moves"', '"task_moods"'),
        ('"locale"', '"x":1,"locale"'),
        ('"task_moves.2"', '"task_moves.1"'),
      ]) {
        expect(source, contains(from));
        expect(
          () => CopyPack.decode(source.replaceFirst(from, to)),
          throwsFormatException,
          reason: to,
        );
      }
    });

    test('takes what was typed as text, never as a gap', () {
      expect(
        fill('{title} moved {m}', {'title': quotedName('{m} \$1'), 'm': '4'}),
        '“{m} \$1” moved 4',
      );
      expect(fill('{title}', {}), isNull);
      expect(quotedName('a\nb\u202e “c”'), '“a b ‘c’”');
      expect(quotedName('👩‍👩‍👧' * 100).length, lessThan(700));
      expect(quotedLine('x' * 201), isEmpty);
    });
  });

  group('the scoring', () {
    test('worked example of the brief', () {
      expect(
        editorial(s: .6, m: .8, r: 1, h: .5, c: .9, n: 1),
        closeTo(65.7, 1e-9),
      );
    });

    test('surprise needs eight weeks and counts ties against it', () {
      const nine = <double>[1, 2, 2, 3, 0, 1, 4, 1, 2];
      expect(surprise(5, nine), closeTo(1 / 3, 1e-12));
      expect(surprise(4, nine), lessThan(1 / 3));
      expect(surprise(5, nine.sublist(0, 7)), 0);
    });

    test('a longer story must gain eight points', () {
      expect(earnsLength(37.5, 45.4), isFalse);
      expect(earnsLength(37.5, 45.5), isTrue);
      expect(earnsLength(.1, 8.1), isTrue);
    });

    Observation two(String subject, double long) => Observation(
      rule: 'tally_zero',
      subject: subject,
      x: 1,
      cap: 1,
      contrast: Contrast.always,
      evidence: subject,
      incidents: {subject},
      cuts: [
        const Cut('tally_zero.short', .5, {}),
        Cut('tally_zero.long', long, const {}),
      ],
    );
    test('only one story may run long, the one that gains most', () {
      final archive = Archive(const []);
      final chosen = chooseCuts([
        score(two('a', .9), archive, monday),
        score(two('b', 1), archive, monday),
      ]);
      expect(
        {for (final s in chosen) s.observation.subject: s.cut.set},
        {'a': 'tally_zero.short', 'b': 'tally_zero.long'},
      );
      expect(
        chooseCuts([
          score(two('a', .5 + 7.9 / 25), archive, monday),
        ]).single.cut.set,
        'tally_zero.short',
      );
      expect(
        chooseCuts([
          score(two('a', .5 + 8 / 25), archive, monday),
        ]).single.cut.set,
        'tally_zero.long',
      );
    });
  });

  group('Plain Tasks', () {
    test('four moves make the paper, unless it was finished', () {
      final issue = write(facts(tasks: [task('a')], events: moves('a', 4)));
      expect(issue.stories.single.score, 37.5);
      expect(issue.stories.single.text, contains('“Task a”'));
      expect(printed(facts(tasks: [task('a')], events: moves('a', 3))), [
        'quiet',
      ]);
      expect(
        printed(
          facts(
            tasks: [task('a', done: true)],
            events: [...moves('a', 4), event('a', 'Completed', on(3))],
          ),
        ),
        ['quiet'],
      );
      expect(
        printed(
          facts(
            tasks: [task('a', done: true)],
            events: [...moves('a', 4), event('a', 'Completed', on(8))],
          ),
        ),
        ['task_moves'],
        reason: 'it was still open when the week closed',
      );
    });

    test('last week\'s story again scores what the brief says', () {
      final archive = [
        past(1, stories: [story('task_moves', 'a')]),
      ];
      final f = facts(
        tasks: [task('a')],
        events: moves('a', 4),
        archive: archive,
      );
      final o = rules['task_moves']!(f).found.single;
      expect(score(o, f.archive, monday).single.total, closeTo(20.44, .01));
      final trace = <String>[];
      write(
        facts(
          tasks: [task('a')],
          events: moves('a', 4),
          archive: [
            past(1, stories: [story('task_moves', 'a', evidence: o.evidence)]),
          ],
        ),
        trace: trace,
      );
      expect(trace, ['task_moves unchanged']);
    });

    test('a change of unknown time silences the task it touched', () {
      Facts with_(Gap gap) => facts(
        tasks: [task('a'), task('b')],
        events: [...moves('a', 4), ...moves('b', 5)],
        gaps: [gap],
      );
      final issue = write(with_(Gap(plainTasks, on(2), on(3), {'a'})));
      expect(issue.stories.single.subject, 'b');
      expect(issue.observed, isFalse);
      expect(issue.measures['task_moves'], isNull);
      expect(printed(with_(Gap(plainTasks, on(2), on(3), {'*'}))), ['quiet']);
      expect(printed(with_(Gap(plainTasks, on(-9), on(-8), {'*'}))), [
        'task_moves',
        'task_moves',
      ]);
    });

    test('a first week part way through reports no totals', () {
      final issue = write(
        facts(tasks: [task('a')], events: moves('a', 6), from: on(1, 1)),
      );
      expect(issue.coveredFrom, addDays(monday, 1));
      expect(issue.stories.single.rule, 'quiet');
    });

    test('every open task at five stars, as the week closed', () {
      final all = [for (var i = 0; i < 8; i++) task('$i', stars: 5)];
      expect(printed(facts(tasks: all)), ['task_stars']);
      expect(printed(facts(tasks: [...all, task('x', stars: 4)])), ['quiet']);
      expect(
        printed(
          facts(
            tasks: [...all, task('new')],
            events: [event('new', 'Created', on(7))],
          ),
        ),
        ['task_stars'],
      );
      expect(
        printed(facts(tasks: all, events: [event('gone', 'Deleted', on(7))])),
        ['quiet'],
        reason: 'nobody knows how many stars the deleted one had',
      );
      expect(
        printed(
          facts(tasks: all, events: [event('0', 'PriorityChanged', on(7), 5)]),
        ),
        ['quiet'],
      );
    });

    test('a task reported done that is open again', () {
      final reported = Story(
        rule: 'x',
        subject: 'a',
        cut: 'x',
        variant: 'x.1',
        text: '',
        evidence: '',
        claims: [
          {'kind': 'done', 'id': 'a'},
        ],
      );
      final f = facts(
        tasks: [task('a')],
        events: [
          event('a', 'Completed', on(-5)),
          event('a', 'Reopened', on(2)),
        ],
        archive: [
          past(1, stories: [reported]),
        ],
      );
      final issue = write(f);
      expect(issue.stories.single.rule, 'task_return');
      expect(issue.stories.single.followUp, '2026-12-14');
      expect(issue.stories.single.score, 70);
      expect(
        printed(
          facts(tasks: [task('a')], events: [event('a', 'Reopened', on(2))]),
        ),
        ['quiet'],
      );
    });
  });

  group('MochaList', () {
    List<MediaEntry> shelf(int each) => [
      for (var i = 0; i < each; i++) ...[
        title('d$i', rating: 4.5, status: MediaStatus.dropped),
        title('f$i', rating: i == 0 ? 2 : (i == 1 ? 4 : 3)),
      ],
    ];
    test('dropped against finished needs enough of each', () {
      expect(printed(facts(media: shelf(8))), ['quiet']);
      final f = facts(media: shelf(20));
      expect(write(f).stories.single.score, closeTo(40, 1e-9));
      expect(write(f).stories.single.text, contains('4.5'));
    });

    test('five in ten minutes beats nine quieter weeks', () {
      List<MediaEntry> burst(int minutes) => [
        for (var i = 0; i < 5; i++)
          title('$i', at: on(2, 20).add(Duration(seconds: minutes * 15 * i))),
      ];
      final archive = [
        for (final (i, was) in <double>[1, 2, 2, 3, 0, 1, 4, 1, 2].indexed)
          past(i + 1, measures: {'media_burst': was}),
      ];
      final issue = write(facts(media: burst(9), archive: archive));
      expect(issue.stories.single.score, closeTo(55, 1e-9));
      expect(
        printed(facts(media: burst(10), archive: archive)),
        ['quiet'],
        reason: 'the fifth came exactly ten minutes after the first',
      );
    });

    test('hardly any scores in use', () {
      final media = [
        for (var i = 0; i < 12; i++) title('$i', rating: i.isEven ? 4 : 5),
      ];
      expect(printed(facts(media: media)), ['media_range']);
      expect(printed(facts(media: [...media, title('x', rating: 1)])), [
        'quiet',
      ]);
      expect(
        printed(
          facts(
            media: media,
            events: [WeekendEvent(mochaList, '0', 'RatingChanged', on(8), 4.0)],
          ),
        ),
        ['quiet'],
        reason: 'what it was before is unknown',
      );
    });
  });

  group('Kronoblok', () {
    const tags = {
      'z': ActivityTag(id: 'z', name: 'Zzz', color: 0),
      'q': ActivityTag(id: 'q', name: 'Quux', color: 0),
    };

    /// Every slot filled, with sleep from midnight for so many half hours.
    Map<String, String> nights(List<int> halves) => {
      for (var day = -2; day < 8; day++)
        for (var slot = 0; slot < 48; slot++)
          slotKey(addDays(monday, day), slot):
              slot < (day < 0 || day > 6 ? 16 : halves[day]) ? 'z' : 'q',
    };

    test('any tag can have a regular time, and none is assumed', () {
      final slots = {
        for (var day = 0; day < 7; day++)
          slotKey(addDays(monday, day), 30): 'q',
      };
      final issue = write(facts(tags: tags, slots: slots));
      expect(issue.stories.single.text, contains('“Quux”'));
      expect(issue.stories.single.text, contains('7'));
      expect(printed(facts(tags: tags)), ['quiet']);
    });

    test('nights are compared only when all are on record', () {
      final slots = nights([10, 20, 16, 16, 16, 16, 16]);
      Observation? range(Map<String, String> slots, [String? sleep = 'z']) =>
          rules['sleep_range']!(
            facts(tags: tags, slots: slots, sleep: sleep),
          ).found.firstOrNull;
      expect(range(slots)!.cuts.single.fields, {
        'mean': '7.9',
        'low': '5',
        'high': '10',
      });
      expect(range(slots, null), isNull);
      expect(range({...slots}..remove(slotKey(monday, 30))), isNull);
      expect(range(nights([12, 20, 16, 16, 16, 16, 16])), isNull);
    });

    test('one night runs through midnight and the end of a month', () {
      final january = Week(DateTime.utc(2026, 12, 28), zone);
      final slots = {
        for (var day = -2; day < 9; day++)
          for (var slot = 0; slot < 48; slot++)
            slotKey(addDays(january.monday, day), slot):
                switch (day) {
                  // New Year's Eve from 20:00 to 06:00.
                  3 => slot >= 40 || slot < 10,
                  4 => slot < 12,
                  _ => slot < 10,
                }
                ? 'z'
                : 'q',
      };
      final nights = rules['sleep_range']!(
        facts(of: january, tags: tags, slots: slots, sleep: 'z'),
      );
      expect(nights.measure, 5, reason: 'ten hours against five');
    });

    test('titles added in sleep', () {
      final slots = nights(List.filled(7, 16));
      final media = [
        for (var i = 0; i < 4; i++) title('$i', at: on(i, 3)),
        title('x', at: on(5, 15)),
      ];
      expect(
        printed(facts(tags: tags, slots: slots, sleep: 'z', media: media)),
        contains('sleep_books'),
      );
      expect(
        rules['sleep_books']!(
          facts(
            tags: tags,
            slots: {...slots}..remove(slotKey(addDays(monday, 5), 30)),
            sleep: 'z',
            media: media,
          ),
        ).found,
        isEmpty,
      );
    });
  });

  group('Daymark', () {
    test('day 100 counts the first day; 100 days gone does not', () {
      final start = addDays(monday, 3 - 99);
      expect(
        printed(
          facts(
            daymark: DaymarkDocument(
              entries: [date('a', start, inclusive: true)],
            ),
            // A milestone alone is worth 45.
          ),
        ),
        ['day_100'],
      );
      expect(
        printed(
          facts(
            daymark: DaymarkDocument(
              entries: [
                date('a', start),
                date('b', addDays(start, 10), inclusive: true),
              ],
            ),
          ),
        ),
        ['quiet'],
      );
    });

    test('several on one day', () {
      final day = addDays(monday, 4);
      DaymarkDocument pile(int k) => DaymarkDocument(
        entries: [for (var i = 0; i < k; i++) date('$i', day)],
      );
      final issue = write(facts(daymark: pile(5)));
      expect(issue.stories.single.text, contains('25 December'));
      expect(printed(facts(daymark: pile(2))), ['quiet']);
    });

    Daymark weekly(List<int> days) => date(
      'w',
      monday,
      resettable: true,
      records: [for (final day in days) on(day, 18)],
    );
    test('five in a row a week apart, after corrections', () {
      expect(
        printed(
          facts(
            daymark: DaymarkDocument(
              entries: [
                weekly([2, -5, -12, -19, -26]),
              ],
            ),
          ),
        ),
        ['last_regular'],
      );
      expect(
        printed(
          facts(
            daymark: DaymarkDocument(
              entries: [
                weekly([2, -5, -11, -19, -26]),
              ],
            ),
          ),
        ),
        ['quiet'],
      );
    });

    test('a gap reported before that has ended', () {
      final since = on(-40, 18);
      final claim = Story(
        rule: 'x',
        subject: 'w',
        cut: 'x',
        variant: 'x.1',
        text: '',
        evidence: '',
        claims: [
          {'kind': 'gap', 'id': 'w', 'sinceUtc': fullStamp(since)},
        ],
      );
      final daymark = DaymarkDocument(
        entries: [
          weekly([-40, 2]),
        ],
      );
      final issue = write(
        facts(
          daymark: daymark,
          archive: [
            past(2, stories: [claim]),
          ],
        ),
      );
      expect(issue.stories.single.rule, 'last_return');
      expect(issue.stories.single.text, contains('42'));
      expect(printed(facts(daymark: daymark)), ['quiet']);
    });
  });

  group('Tally', () {
    test('back to zero, told short unless it went up and then down', () {
      final mixed = [
        for (var i = 0; i < 24; i++) (on(1, 8, i), i.isEven ? '1' : '-1'),
      ];
      final climb = [
        for (var i = 0; i < 24; i++) (on(1, 8, i), i < 12 ? '1' : '-1'),
      ];
      expect(printed(facts(tally: tally(mixed))), ['tally_zero']);
      expect(write(facts(tally: tally(mixed))).stories.single.score, 50);
      expect(printed(facts(tally: tally(climb))), ['tally_zero.long']);
      expect(printed(facts(tally: tally(climb.sublist(1)))), ['tally_undo']);
      expect(printed(facts(tally: tally(const []))), ['quiet']);
    });

    test('a long way for a little, in exact decimals', () {
      List<(DateTime, String)> wander(String last) => [
        for (final (i, amount) in [
          '0.1',
          '0.2',
          '-0.3',
          '0.4',
          '-0.4',
          last,
        ].indexed)
          (on(1, 8, i), amount),
      ];
      final f = facts(tally: tally(wander('0.1')));
      expect(printed(f), ['tally_undo']);
      expect(write(f).stories.single.figures['net'], '0.1');
      expect(printed(facts(tally: tally(wander('0.2')))), ['quiet']);
    });
  });

  group('Meigen', () {
    test('last one, three times', () {
      List<(DateTime, String)> said(int minute) => [
        (on(1, 20), 'Last one.'),
        (on(1, 21), 'last one.'),
        (on(1, 22, minute), 'LAST ONE. '),
      ];
      final long = write(facts(meigen: lines(said(0)))).stories.first;
      expect((long.cut, long.score), ('meigen_last.long', 50));
      final short = write(facts(meigen: lines(said(1)))).stories.first;
      expect((short.cut, short.score), ('meigen_last', 37.5));
      expect(short.text, contains('22 December'));
      expect(
        printed(facts(meigen: lines([...said(0), (on(1, 23, 30), 'Hello')]))),
        ['quiet'],
      );
      expect(printed(facts(meigen: lines(said(0)), quotes: false)), ['quiet']);
    });

    test('the same line on several days', () {
      final said = lines([
        for (var day = 0; day < 5; day++) (on(day, 9 + day), 'Onwards'),
      ]);
      expect(
        write(facts(meigen: said)).stories.single.text,
        contains('“Onwards”'),
      );
      final edited = said.put(
        said.lines.first.corrected('Onwards', const LineStyle(), on(6)),
      );
      expect(
        rules['meigen_repeat']!(facts(meigen: edited)).measure,
        4,
        reason: 'an edited line may not have said this then',
      );
    });

    test('on the hour, but not when two devices overlapped', () {
      final run = [for (var i = 0; i < 6; i++) (on(1, 8 + i), 'Line $i')];
      expect(printed(facts(meigen: lines(run))), ['meigen_clock']);
      expect(
        printed(facts(meigen: lines([...run, (on(1, 13, 20), 'Elsewhere')]))),
        ['quiet'],
      );
    });
  });

  group('an issue', () {
    test('has five stories at most, best first, always the same', () {
      final f = facts(
        tasks: [for (var i = 0; i < 8; i++) task('$i')],
        events: [for (var i = 0; i < 8; i++) ...moves('$i', 4 + i ~/ 2)],
      );
      final issue = write(f);
      expect(issue.stories, hasLength(5));
      expect(
        [for (final s in issue.stories) s.subject],
        ['6', '7', '4', '5', '2'],
      );
      expect(issue.encode(), write(f).encode());
      expect({for (final s in issue.stories) s.variant}.length, greaterThan(1));
    });

    test('uses the lines printed longest ago', () {
      final archive = [
        for (var i = 1; i <= 7; i++)
          past(
            i,
            stories: [
              Story(
                rule: 'task_moves',
                subject: 'other$i',
                cut: 'task_moves',
                variant: 'task_moves.$i',
                text: '',
                evidence: '',
              ),
            ],
          ),
      ];
      expect(
        write(
          facts(tasks: [task('a')], events: moves('a', 4), archive: archive),
        ).stories.single.variant,
        'task_moves.8',
      );
    });

    test('reads back as it was written, and nonsense does not', () {
      final issue = write(facts(tasks: [task('a')], events: moves('a', 4)));
      expect(Issue.decode(issue.encode()).encode(), issue.encode());
      expect(() => Issue.decode('{}'), throwsFormatException);
      final later = writeIssue(
        facts(tasks: [task('b')], events: moves('b', 4)),
        pack,
        week.end.add(const Duration(hours: 1)),
      );
      expect(Issue.first(later, issue), same(issue));
      expect(Issue.first(issue, later), same(issue));
    });

    test('is about the quiet in the fourth quiet week only', () {
      Story none(String rule) => story(rule, 'quiet');
      List<Issue> weeks(int count, {bool observed = true}) => [
        for (var i = 1; i <= count; i++)
          past(i, stories: [none('quiet')], observed: observed || i > 1),
      ];
      List<String> after(List<Issue> archive) =>
          printed(facts(tasks: const [], archive: archive));
      expect(after(weeks(2)), ['quiet']);
      expect(after(weeks(3)), ['quiet_four']);
      expect(after(weeks(4)), ['quiet']);
      expect(after(weeks(3, observed: false)), ['quiet']);
      expect(
        printed(facts(archive: weeks(3))),
        ['quiet'],
        reason: 'no tool in use is not a quiet week',
      );
    });

    test('does not tell the same incident twice', () {
      final said = lines([
        (on(1, 20), 'Last one'),
        (on(1, 21), 'Last one'),
        (on(1, 22), 'Last one'),
        (on(2, 0), 'Last one'),
        (on(3, 0), 'Last one'),
        (on(4, 0), 'Last one'),
        (on(5, 0), 'Last one'),
      ]);
      final trace = <String>[];
      final issue = write(facts(meigen: said), trace: trace);
      expect(issue.stories.single.rule, 'meigen_last');
      expect(trace, contains('meigen_repeat same incident'));
    });
  });
}
