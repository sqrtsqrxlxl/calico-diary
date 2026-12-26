import 'dart:convert';
import 'dart:io';

import 'package:calico/apps/daymark/model.dart';
import 'package:calico/apps/media_log/controller.dart';
import 'package:calico/apps/media_log/model.dart';
import 'package:calico/apps/meigen/model.dart';
import 'package:calico/apps/plain_tasks/controller.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/apps/tally/decimal.dart';
import 'package:calico/apps/tally/model.dart';
import 'package:calico/calendar.dart';
import 'package:calico/model.dart';
import 'package:calico/portable.dart';
import 'package:calico/weekend/desk.dart';
import 'package:calico/weekend/events.dart';
import 'package:calico/weekend/identity.dart';
import 'package:calico/weekend/issue.dart';
import 'package:calico/weekend/outbox.dart';
import 'package:calico/weekend/pack.dart';
import 'package:calico/weekend/rules.dart';
import 'package:calico/weekend/zone.dart';
import 'package:calico/workspace.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_clock.dart';
import '../support/memory_directory.dart';

/// Thirteen weeks in the life of nobody, lived through the real tools one edit
/// at a time and printed every Monday by the real newspaper.
///
/// `CALICO_DEMO=<folder that does not exist yet>` also saves the diary there,
/// to be opened in the app.
const files = Sources(
  tasks: 'Plain Tasks/tasks.txt',
  media: 'MochaList/mochalist.json',
  kronoblok: 'Kronoblok/kronoblok.json',
  daymark: 'Daymark/daymark.json',
  tally: 'Tally/tally.json',
  meigen: 'Meigen/meigen.md',
);
final london = ReportingZone('Europe/London');
String prettyJson(Object? value) =>
    const JsonEncoder.withIndent('  ').convert(value);
final firstMonday = DateTime.utc(2026, 9, 28);

/// The instant of a London wall-clock time in [week] (0 is the first), on
/// [day] (0 is Monday).
DateTime at(int week, int day, int hour, [int minute = 0, int second = 0]) {
  final wall = addDays(
    firstMonday,
    week * 7 + day,
  ).add(Duration(hours: hour, minutes: minute, seconds: second));
  return wall.subtract(london.offset(wall));
}

const oldTasks = '''
This week

[] Apologise to the printer
[] Find out what the third light switch does; **;
[] Cancel the gym that closed in spring; ***;
[] Descale the kettle before it descales me

---

Next week, definitely

[] Alphabetise the spices by emotional impact; *;
[] Fix the door that sighs; **;
[] Write the difficult email; ****;

---

Somebody else's problem

[] Return the neighbour's ladder; **;
[] Learn one recipe that is not toast; *;
[] Sort out the cupboard
''';

const finished = [
  'Spreadsheet: The Musical',
  'The Sofa Who Knew Too Much',
  'Twelve Angry Geese',
  'Murder at the Garden Centre',
  'Kettle: A Love Story',
  'The Lord of the Bins',
  'Gone With the Wi-Fi',
  'Reasonably Fast, Quite Cautious',
  'A Brief History of Naps',
  'The Great Escape Room',
  'Lawn Order',
  'Dial M for Mumbling',
];
const dropped = [
  'The Unbearable Lightness of Having No Milk',
  'Raiders of the Lost Remote',
  'Les Miserable Commuters',
  'Swan Pond',
  'The Hound of the Basket Meals',
  'Wuthering Bungalows',
  'The Phantom of the Office',
  'Waiting for Gordon',
  'Much Ado About Parking',
  'The Taming of the Duvet',
  'Jurassic Car Park',
  'Bake to the Future',
  'The Cherry Orchard Centre',
  'A Streetcar Replaced by a Bus',
];
const nightly = [
  'How to Fall Asleep in Nine Easy Volumes',
  'The Owl Who Minded His Own Business',
  'Insomnia for Beginners',
  'One Hundred Years of Snoring',
];

const tags = {
  'sleep': 'Sleep',
  'work': 'Pretending to work',
  'tea': 'Making tea, forgetting tea',
  'octopus': 'Reading about octopuses',
  'fridge': 'Staring into the fridge',
  'glasses': 'Looking for my glasses',
  'sofa': 'Negotiating with the sofa',
};
const colours = [
  0xff9a88b0,
  0xff7f93ad,
  0xffcfa16e,
  0xff8fae9a,
  0xffc9937b,
  0xffb9a45f,
  0xffa58a94,
];

/// Every half hour that is filled in, up to the end of [until].
Map<String, String> slots(DateTime until) {
  final result = <String, String>{};
  void fill(int week, int day, int from, int to, String tag) {
    for (var s = from; s < to; s++) {
      final date = addDays(firstMonday, week * 7 + day + (s / 48).floor());
      result[slotKey(date, s % 48)] = tag;
    }
  }

  const rest = ['work', 'tea', 'octopus', 'sofa', 'work', 'fridge', 'glasses'];
  void waking(int week, int day, int from, int to) {
    for (var s = from; s < to; s += 4) {
      fill(week, day, s, s + 4 > to ? to : s + 4, rest[(s ~/ 4 + day) % 7]);
    }
  }

  for (var week = 0; week < 13; week++) {
    // Most weeks the diary is only kept every other day.
    for (final day in [0, 2, 4, 6]) {
      fill(week, day, 0, 15, 'sleep');
      waking(week, day, 15, 48);
    }
  }
  // One week it is kept to the half hour, which is a mistake.
  final nights = [(4, 9), (0, 16), (-3, 21), (1, 14), (-1, 19), (3, 10)];
  for (final (day, (from, length)) in [...nights, (-2, 20)].indexed) {
    waking(6, day, 0, 48);
    fill(6, day, from, from + length, 'sleep');
  }
  for (var day = 0; day < 7; day++) {
    fill(7, day, 47, 48, 'fridge');
    fill(11, day, 16, 17, 'glasses');
  }
  result.removeWhere(
    (key, _) => key.compareTo(slotKey(dayOf(london.wall(until)), 40)) > 0,
  );
  return result;
}

DaymarkDocument daymarks() {
  final since = stamp(DateTime.utc(2026, 8, 1, 9));
  Daymark yearly(String title, int year, int month, int day, String emoji) =>
      Daymark(
        id: newId(),
        title: title,
        createdAt: since,
        date: DateTime.utc(year, month, day),
        repeat: Repeat.yearly,
        emoji: emoji,
      );
  Daymark again(String title, List<DateTime> times, String emoji) => Daymark(
    id: newId(),
    title: title,
    createdAt: since,
    date: london.day(times.last),
    resettable: true,
    emoji: emoji,
    records: [for (final time in times) Occurrence(id: newId(), at: time)],
  );
  return const DaymarkDocument().withEntries([
    Daymark(
      id: newId(),
      title: 'My feud with the pigeon',
      createdAt: stamp(DateTime.utc(2026, 8, 11, 9)),
      // Day 100 is Wednesday 18 November.
      date: DateTime.utc(2026, 8, 11),
      countFirstDay: true,
      emoji: '🐦',
    ),
    yearly('The custard incident', 2019, 11, 5, '🍮'),
    yearly('The fridge\'s birthday', 2021, 11, 5, '🎂'),
    yearly('National Find Your Other Sock Day', 2020, 11, 5, '🧦'),
    yearly('Anniversary of the good parking space', 2023, 11, 5, '🅿️'),
    yearly('Day we do not mention at dinner', 2018, 11, 5, '🤫'),
    yearly('Office Christmas party', 2022, 12, 18, '🎉'),
    yearly('Annual apology for the Christmas party', 2022, 12, 18, '💐'),
    yearly('The cat\'s half-birthday', 2024, 12, 18, '🐈'),
    yearly('Tangled Lights Day', 2020, 12, 18, '🎄'),
    yearly('Last posting date for good intentions', 2021, 12, 18, '📮'),
    again('Forgot bin day', [
      for (var week = 5; week < 10; week++) at(week, 3, 7, 40),
    ], '🗑️'),
    again('Watered the plastic plant', [
      at(1, 1, 18),
      at(4, 5, 11),
      at(8, 2, 20),
    ], '🪴'),
  ]);
}

TallyDocument tallies() {
  Counter counter(String name, String unit, List<(DateTime, int)> changes) =>
      Counter(
        id: newId(),
        name: name,
        unit: unit,
        createdAt: stamp(at(0, 0, 8)),
        step: Decimal.one,
        changes: [
          for (final (time, amount) in changes)
            TallyChange(
              id: newId(),
              at: time,
              amount: Decimal.parse('$amount'),
            ),
        ],
      );
  List<(DateTime, int)> run(int week, List<int> amounts) => [
    for (final (i, amount) in amounts.indexed)
      (at(week, i * 5 ~/ amounts.length, 9, i * 15), amount),
  ];
  return TallyDocument(
    counters: [
      counter('Early nights I have promised', '', [
        (at(1, 2, 21), 1),
        ...run(4, [for (var i = 0; i < 12; i++) i.isEven ? 1 : -1]),
      ]),
      counter('Biscuits I admit to', 'biscuits', [
        (at(0, 1, 15), 2),
        (at(2, 3, 16), 1),
        ...run(7, [3, -3, 4, -4, 2, -2, 1]),
      ]),
      counter('Confidence', '', [
        (at(3, 0, 10), 5),
        ...run(9, [for (var i = 0; i < 24; i++) i < 12 ? 1 : -1]),
      ]),
      counter('Unread emails', 'emails', [
        (at(0, 0, 9), 412),
        ...run(11, [12, -12, 15, -14, 8, -8]),
      ]),
      counter('Opinions about the thermostat', '', [
        ...run(12, [for (var i = 0; i < 14; i++) i.isEven ? 1 : -1]),
      ]),
    ],
  );
}

MeigenDocument lines() {
  var document = const MeigenDocument();
  void say(DateTime time, String text) => document = document.put(
    MeigenLine(
      id: newId(),
      at: time,
      written: writtenStamp(time, london.wall(time)),
      text: text,
    ),
  );
  void daily(int week, String text) {
    for (var day = 0; day < 5; day++) {
      say(at(week, day, 8, 10 + day), text);
    }
  }

  say(at(0, 2, 22), 'The soup was a warning.');
  say(at(2, 5, 14), 'I have been on hold so long I know the harmonies.');
  daily(4, 'The pigeon is back.');
  for (final (hour, minute) in [(20, 0), (21, 30), (23, 10)]) {
    say(at(5, 5, hour, minute), 'Last one');
  }
  for (final (i, text) in [
    'It is one o\'clock and I have had an idea.',
    'It is two o\'clock and the idea was a sandwich.',
    'It is three o\'clock. The sandwich has consequences.',
    'It is four o\'clock and I forgive the sandwich.',
    'It is five o\'clock. New sandwich.',
  ].indexed) {
    say(at(6, 5, 13 + i, 0, 20 * i), text);
  }
  say(at(8, 3, 19), 'Nothing happened today, and it took all day.');
  for (var i = 0; i < 3; i++) {
    say(at(10, 4, 20 + i, 15), 'Last one.');
  }
  daily(11, 'I will not buy another notebook.');
  daily(12, 'There is still cheese.');
  return document;
}

void main() {
  test('thirteen weeks in the life of nobody', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final root = MemoryDirectory();
    final clock = FakeClock(at(0, 0, 0), offset: london.offset);
    final asleep = MediaDocument.empty().copyWith(
      entries: [
        for (final title in dropped)
          MediaEntry(
            id: newId(),
            title: title,
            description: '',
            tagId: 'film',
            status: MediaStatus.onHold,
            createdAt: '2026-06-01T19:00:00.000Z',
            updatedAt: '2026-06-01T19:00:00.000Z',
          ),
      ],
    );
    final now = at(12, 5, 20, 30), kept = slots(now);
    root.files.addAll({
      files.tasks!: oldTasks,
      files.media!: asleep.encode(),
      files.daymark!: daymarks().encode(),
      files.tally!: tallies().encode(),
      files.meigen!: lines().encode(),
      files.kronoblok!:
          '${prettyJson({
            'schema': 2,
            'app': 'kronoblok',
            'storage': 'monthly',
            'revision': newId(),
            'clock': 1,
            'tags': [
              for (final (i, tag) in tags.entries.indexed) {'id': tag.key, 'name': tag.value, 'color': colours[i], 'archived': false},
            ],
          })}\n',
    });
    for (final month in {for (final key in kept.keys) key.substring(0, 7)}) {
      root.files['Kronoblok/kronoblok.months/$month.json'] =
          '${prettyJson({
            'schema': 1,
            'app': 'kronoblok_month',
            'revision': newId(),
            'clock': 1,
            'month': month,
            'slots': {for (final e in kept.entries)
              if (e.key.startsWith(month)) e.key: e.value},
          })}\n';
    }

    final outcomes = <String>{};
    final pack = File(
      'assets/weekend/weekend-update.en-GB.json',
    ).readAsStringSync();
    final desk = WeekendDesk(
      outbox: Outbox(),
      clock: clock,
      loadPack: () async => pack,
      trace: (rule, _, outcome) => outcomes.add('$rule: $outcome'),
    );
    addTearDown(desk.dispose);
    await desk.attach(root);
    await desk.open(files);
    expect(desk.error, isNull);
    expect(desk.settings!.zone, 'Europe/London');

    final tasks = TodoController();
    addTearDown(tasks.dispose);
    await tasks.connect(
      WorkspaceTextStore(DataFile(root, files.tasks!)),
      remember: false,
    );
    tasks.onSaved = (before, after, hint, undo) => desk.record(
      app: plainTasks,
      path: files.tasks!,
      before: before,
      after: after,
      hint: hint,
      undo: undo,
    );
    final media = MediaController(DataFile(root, files.media!));
    addTearDown(media.dispose);
    await media.initialize();
    media.onSaved = (before, after, undo) => desk.record(
      app: mochaList,
      path: files.media!,
      before: before,
      after: after,
      undo: undo,
    );

    // What was done in the two tools that keep no history of their own.
    final diary = <(DateTime, Future<void> Function())>[];
    void then(DateTime time, Future<void> Function() edit) =>
        diary.add((time, edit));
    TodoTask task(String title) =>
        tasks.document.tasks.singleWhere((t) => t.title == title);
    void move(DateTime time, String title, String list) => then(
      time,
      () => tasks.save(
        tasks.document.source,
        tasks.document.moveTasks([
          task(title),
        ], tasks.document.groups.firstWhere((g) => g.list == list)),
      ),
    );
    Future<void> change(String title, {String? to, int? stars}) {
      final old = task(title);
      return tasks.save(
        tasks.document.source,
        tasks.document.updateTask(
          old,
          title: to ?? title,
          due: old.due ?? '',
          notify: old.notify ?? '',
          stars: stars ?? old.stars,
        ),
        hint: TaskHint(
          edited: tasks.document.tasks.indexOf(old),
          sameOrder: true,
        ),
      );
    }

    void rename(int week, List<String> titles) {
      for (var i = 1; i < titles.length; i++) {
        then(at(week, i, 11), () => change(titles[i - 1], to: titles[i]));
      }
    }

    void add(DateTime time, String title) => then(
      time,
      () => media.saveEntry(
        MediaEntry(
          id: newId(),
          title: title,
          description: '',
          tagId: 'book',
          status: MediaStatus.planned,
          createdAt: stamp(clock.now()),
          updatedAt: stamp(clock.now()),
        ),
      ),
    );
    void rate(DateTime time, String title, MediaStatus status, double rating) =>
        then(time, () {
          final entry = media.document.entries.singleWhere(
            (e) => e.title == title,
          );
          return media.saveEntry(
            MediaEntry.fromJson({
              ...entry.toJson(),
              'status': status.id,
              'rating': rating,
              'updatedAt': stamp(clock.now()),
            }),
          );
        });

    const here = 'This week', later = 'Next week, definitely';
    const theirs = 'Somebody else\'s problem';
    for (final (day, list) in [here, theirs, later, theirs].indexed) {
      move(at(4, day, 17), 'Fix the door that sighs', list);
    }
    for (final (i, title) in finished.indexed) {
      add(at(5, 1, 19, 0, 40 * i), title);
      rate(at(6, 5, 11, i), title, MediaStatus.finished, i.isEven ? 2 : 2.5);
    }
    rename(6, [
      'Sort out the cupboard',
      'Really sort out the cupboard',
      'Cupboard: the reckoning',
      'Make peace with the cupboard',
    ]);
    for (final (i, title) in nightly.indexed) {
      add(at(9, i * 2, 3, 12), title);
    }
    add(at(9, 2, 14, 5), 'Desk Yoga for the Easily Seen');
    for (final (i, title) in dropped.indexed) {
      rate(at(10, 1, 20, i), title, MediaStatus.dropped, i.isEven ? 5 : 4.5);
    }
    then(at(10, 2, 9), () async {
      for (final title in [for (final t in tasks.document.tasks) t.title]) {
        await change(title, stars: 5);
        clock.pass(const Duration(seconds: 5));
      }
    });
    for (final (i, list) in [
      for (var i = 0; i < 8; i++) [later, theirs, here][i % 3],
    ].indexed) {
      move(at(11, i ~/ 2, 10 + i), 'Apologise to the printer', list);
    }
    rename(12, [
      'Write the difficult email',
      'Write the quite difficult email',
      'Write the email in January',
      'Consider becoming someone who phones',
    ]);
    // The paper comes out each Monday at nine.
    for (var week = 1; week <= 12; week++) {
      then(at(week, 0, 9), () => desk.publish(files));
    }

    Future<void> live() async {
      for (final (time, edit) in diary) {
        clock.instant = time;
        await edit();
        expect(tasks.error, isNull);
        expect(media.error, isNull);
        await desk.publish(files);
        expect(desk.error, isNull);
      }
    }

    diary.sort((a, b) => a.$1.compareTo(b.$1));
    await live();
    clock.instant = now;
    await desk.publish(files);
    expect(desk.error, isNull);
    final folder = Platform.environment['CALICO_DEMO'];
    if (folder != null) {
      expect(Directory(folder).existsSync(), isFalse, reason: 'Already there');
      for (final MapEntry(key: path, value: contents) in root.files.entries) {
        File('$folder/$path')
          ..createSync(recursive: true)
          ..writeAsStringSync(contents, flush: true);
      }
    }
    // And the week still being lived.
    clock.instant = at(13, 0, 9);
    await desk.publish(files);
    expect(desk.error, isNull);

    if (folder != null) {
      for (final issue in desk.issues.reversed) {
        // ignore: avoid_print
        print('\n${issue.key}${issue.observed ? '' : ' (not observed)'}');
        for (final story in issue.stories) {
          // ignore: avoid_print
          print(
            '  ${story.cut} ${story.score.toStringAsFixed(1)}: '
            '${story.text}',
          );
        }
      }
      // ignore: avoid_print
      print((outcomes.toList()..sort()).join('\n'));
    }

    expect(desk.issues, hasLength(13));
    expect(desk.issues.every((issue) => issue.observed), isTrue);
    Set<String> cuts(int week) => {
      for (final Story story in desk.issues[12 - week].stories) story.cut,
    };
    expect(
      [for (var week = 0; week < 13; week++) cuts(week)],
      [
        {'quiet'},
        {'quiet'},
        {'quiet'},
        {'quiet_four'},
        {'task_moves', 'tally_zero', 'meigen_repeat'},
        {'media_burst', 'date_pile', 'meigen_last'},
        {'sleep_range', 'task_names', 'media_range', 'meigen_clock'},
        {'tally_undo', 'day_100', 'tag_run'},
        {'quiet'},
        {'sleep_books', 'last_regular', 'tally_zero.long'},
        {'task_stars', 'media_drop', 'meigen_last.long'},
        hasLength(5),
        {'task_names', 'tally_zero', 'meigen_repeat'},
      ],
    );
    // Every kind of story but the two that follow up an earlier one, which
    // no line in the pack can set up.
    final printed = {
      for (final issue in desk.issues)
        for (final story in issue.stories) story.rule,
    };
    expect(rules.keys.toSet().difference(printed), {
      'task_return',
      'last_return',
    });
    // And nothing but the pack's own lines.
    final sets = CopyPack.decode(pack).sets;
    for (final issue in desk.issues) {
      for (final story in issue.stories) {
        final line = sets[story.cut]!.singleWhere((v) => v.id == story.variant);
        final shape = line.text
            .split(RegExp(r'\{\w+\}'))
            .map(RegExp.escape)
            .join('.+');
        expect(story.text, matches(RegExp('^$shape\$')));
      }
    }
  });
}
