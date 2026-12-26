import 'dart:math';

import '../apps/daymark/model.dart';
import '../apps/media_log/model.dart';
import '../apps/meigen/model.dart';
import '../apps/tally/decimal.dart';
import '../apps/tally/model.dart';
import '../calendar.dart';
import '../model.dart' show ActivityTag, slotKey, slotTime;
import 'events.dart';
import 'identity.dart';
import 'pack.dart';
import 'scoring.dart';
import 'zone.dart';

/// A stretch in which some records were changed by something that kept no
/// history: another program, or a calico that does not write any.
class Gap {
  const Gap(this.app, this.from, this.to, this.ids);
  final String app;
  final DateTime from, to;

  /// The records touched; `*` stands for all of them.
  final Set<String> ids;

  bool overlaps(DateTime start, DateTime end) =>
      from.isBefore(end) && to.isAfter(start);
  bool touches(String id) => ids.contains(id) || ids.contains('*');

  Map<String, Object?> toJson() => {
    'app': app,
    'fromUtc': fullStamp(from),
    'toUtc': fullStamp(to),
    'ids': ids.toList()..sort(),
  };
  factory Gap.fromJson(Map<String, dynamic> value) => Gap(
    value['app'] as String,
    DateTime.parse(value['fromUtc'] as String),
    DateTime.parse(value['toUtc'] as String),
    {for (final id in value['ids'] as List) id as String},
  );
}

/// What the event log supports saying about one week.
class History {
  History(Iterable<WeekendEvent> events, this.gaps) {
    for (final event in events.toList()..sort(WeekendEvent.compare)) {
      (_byId[(event.app, event.id)] ??= []).add(event);
    }
  }
  final List<Gap> gaps;
  final Map<(String, String), List<WeekendEvent>> _byId = {};

  List<WeekendEvent> of(String app, String id) => _byId[(app, id)] ?? const [];
  Iterable<WeekendEvent> all(String app) sync* {
    for (final entry in _byId.entries) {
      if (entry.key.$1 == app) yield* entry.value;
    }
  }

  bool unsure(String app, String id, DateTime from, DateTime to) =>
      _contradicts(app, id) ||
      gaps.any((g) => g.app == app && g.touches(id) && g.overlaps(from, to));

  /// Two devices each recorded the same change while apart, so the order the
  /// log shows is not the order it happened in.
  bool _contradicts(String app, String id) {
    final last = <String, Object?>{};
    for (final event in of(app, id)) {
      final (kind, value) = switch (event.action) {
        'Completed' => ('done', true),
        'Reopened' => ('done', false),
        'PriorityChanged' ||
        'StatusChanged' ||
        'RatingChanged' => (event.action, event.value),
        _ => ('', null),
      };
      if (kind.isEmpty) continue;
      if (last.containsKey(kind) && last[kind] == value) return true;
      last[kind] = value;
    }
    return false;
  }

  /// The value [actions] had at [close], working back from [now]. `known` is
  /// false when a later change hides what it was.
  ({bool known, T? value}) at<T>(
    String app,
    String id,
    DateTime close,
    T? now,
    Set<String> actions,
    T? Function(WeekendEvent) read,
  ) {
    final events = of(app, id).where((e) => actions.contains(e.action));
    if (!events.any((e) => !e.at.isBefore(close))) {
      return (known: true, value: now);
    }
    final before = events.where((e) => e.at.isBefore(close)).lastOrNull;
    return before == null
        ? (known: false, value: null)
        : (known: true, value: read(before));
  }

  bool createdFrom(String app, String id, DateTime close) =>
      of(app, id).any((e) => e.action == 'Created' && !e.at.isBefore(close));

  /// Whether a record that was there at [close] has gone since.
  bool lostSince(String app, DateTime close, Set<String> present) =>
      all(app).any(
        (e) =>
            e.action == 'Deleted' &&
            !e.at.isBefore(close) &&
            !createdFrom(app, e.id, close),
      ) ||
      gaps.any(
        (g) =>
            g.app == app &&
            g.to.isAfter(close) &&
            (g.ids.contains('*') || g.ids.any((id) => !present.contains(id))),
      );
}

/// Everything the rules may look at for one closed week. A tool that is not in
/// use is null, which is not the same as one with nothing in it.
class Facts {
  Facts({
    required this.week,
    required this.coveredFrom,
    required this.history,
    required this.archive,
    this.tasks,
    this.media,
    this.tags,
    this.slots = const {},
    this.sleepTag,
    this.daymark,
    this.daymarkCurrent = true,
    this.tally,
    this.meigen,
    this.quotes = true,
    this.conflicted = const {},
    this.zoneReliable = true,
  });
  final Week week;

  /// When the event log starts, which may be part way through [week].
  final DateTime coveredFrom;
  final History history;

  /// Only the issues before [week].
  final Archive archive;
  final List<TaskRecord>? tasks;
  final List<MediaEntry>? media;
  final Map<String, ActivityTag>? tags;
  final Map<String, String> slots;
  final String? sleepTag;
  final DaymarkDocument? daymark;

  /// Whether Daymark's settings can still be taken for the week's own.
  final bool daymarkCurrent;
  final TallyDocument? tally;
  final MeigenDocument? meigen;

  /// Whether lines from Meigen may be printed.
  final bool quotes;

  /// Tools with an unresolved second copy of their file.
  final Set<String> conflicted;

  /// Whether the diary's local slots can be matched to UTC instants.
  final bool zoneReliable;

  bool get partial => coveredFrom.isAfter(week.start);

  /// Whether nothing happened to this tool's records behind the log's back.
  bool logged(String app) =>
      !partial &&
      !conflicted.contains(app) &&
      !history.gaps.any(
        (g) => g.app == app && g.overlaps(week.start, week.end),
      );

  bool get observed =>
      !partial &&
      conflicted.isEmpty &&
      (tasks == null || logged(plainTasks)) &&
      (media == null || logged(mochaList)) &&
      (tasks ?? media ?? tags ?? daymark ?? tally ?? meigen) != null;

  /// Tasks known to have been open when the week closed.
  late final List<TaskRecord> openAtClose = [
    for (final task in tasks ?? const <TaskRecord>[])
      if (!history.createdFrom(plainTasks, task.id, week.end) &&
          !history.unsure(plainTasks, task.id, week.end, _ever) &&
          !_doneAtClose(task))
        task,
  ];

  bool _doneAtClose(TaskRecord task) {
    // The first change after the close says what it changed from.
    for (final event in history.of(plainTasks, task.id)) {
      if (event.at.isBefore(week.end)) continue;
      if (event.action == 'Completed') return false;
      if (event.action == 'Reopened') return true;
    }
    return task.done;
  }

  /// Titles catalogued since coverage began, by the log or, where that is
  /// silent, by the entry's own date.
  late final Map<String, DateTime> additions = () {
    final result = <String, DateTime>{};
    for (final entry in media ?? const <MediaEntry>[]) {
      result[entry.id] = DateTime.parse(entry.createdAt).toUtc();
    }
    for (final event in history.all(mochaList)) {
      if (event.action == 'Created') result[event.id] = event.at;
    }
    result.removeWhere(
      (_, at) => !week.contains(at) || at.isBefore(coveredFrom),
    );
    return result;
  }();
}

final _ever = DateTime.utc(9999);

/// What a rule found: every observation past its entry predicate, and the
/// week's largest figure whether or not it was. Null when the week cannot be
/// compared with others.
typedef Findings = ({List<Observation> found, double? measure});

typedef Rule = Findings Function(Facts facts);

const Findings _nothing = (found: [], measure: null);

/// The rules that make ordinary stories, by the name of their set of lines.
/// `quiet_four` is worked out after these, from what they left.
const rules = <String, Rule>{
  'task_moves': _taskMoves,
  'task_names': _taskNames,
  'task_return': _taskReturn,
  'task_stars': _taskStars,
  'media_range': _mediaRange,
  'media_drop': _mediaDrop,
  'media_burst': _mediaBurst,
  'tag_run': _tagRun,
  'sleep_range': _sleepRange,
  'sleep_books': _sleepBooks,
  'date_pile': _datePile,
  'day_100': _day100,
  'last_regular': _lastRegular,
  'last_return': _lastReturn,
  'tally_zero': _tallyZero,
  'tally_undo': _tallyUndo,
  'meigen_repeat': _meigenRepeat,
  'meigen_last': _meigenLast,
  'meigen_clock': _meigenClock,
};

double _most(Iterable<num> values) =>
    values.fold(0, (a, b) => b > a ? b.toDouble() : a);

/// "4", "7.6", "3.25": rounded, with nothing after it that says nothing.
String decimalLabel(double value, int places) =>
    value.toStringAsFixed(places).replaceFirst(RegExp(r'\.?0+$'), '');

// Plain Tasks

Findings _taskCounts(
  Facts f,
  String rule,
  String action,
  String field,
  int entry,
  double cap,
) {
  if (f.tasks == null || f.partial || f.conflicted.contains(plainTasks)) {
    return _nothing;
  }
  final counts = {
    for (final task in f.openAtClose)
      if (!f.history.unsure(plainTasks, task.id, f.week.start, f.week.end))
        task: f.history
            .of(plainTasks, task.id)
            .where((e) => e.action == action && f.week.contains(e.at))
            .toList(),
  };
  return (
    found: [
      for (final MapEntry(key: task, value: events) in counts.entries)
        if (events.length >= entry)
          Observation(
            rule: rule,
            subject: task.id,
            x: events.length.toDouble(),
            cap: cap,
            contrast: Contrast.always,
            evidence: events.map((e) => e.atUtc).join(' '),
            incidents: {
              for (final e in events) '$action ${task.id} ${e.atUtc}',
            },
            figures: {field: events.length},
            fields: {
              'title': quotedName(task.title),
              field: '${events.length}',
            },
          ),
    ],
    measure: f.logged(plainTasks)
        ? _most(counts.values.map((events) => events.length))
        : null,
  );
}

Findings _taskMoves(Facts f) =>
    _taskCounts(f, 'task_moves', 'Moved', 'm', 4, 8);
Findings _taskNames(Facts f) =>
    _taskCounts(f, 'task_names', 'Renamed', 'r', 3, 6);

Findings _taskReturn(Facts f) {
  if (f.tasks == null || f.conflicted.contains(plainTasks)) return _nothing;
  final found = <Observation>[];
  for (final task in f.openAtClose) {
    final claim = f.archive.stories
        .where(
          (e) =>
              e.$2.claims.any((c) => c['kind'] == 'done' && c['id'] == task.id),
        )
        .firstOrNull;
    final reopened = f.history
        .of(plainTasks, task.id)
        .where((e) => e.action == 'Reopened' && f.week.contains(e.at))
        .lastOrNull;
    if (claim == null || reopened == null) continue;
    found.add(
      Observation(
        rule: 'task_return',
        subject: task.id,
        x: 1,
        cap: 1,
        contrast: Contrast.always,
        evidence: reopened.atUtc,
        incidents: {'Reopened ${task.id} ${reopened.atUtc}'},
        followUp: claim.$1.key,
        fields: {'title': quotedName(task.title)},
      ),
    );
  }
  return (
    found: found,
    measure: f.logged(plainTasks) ? (found.isEmpty ? 0 : 1) : null,
  );
}

/// Five stars is as many as the app gives.
const _mostStars = 5;

Findings _taskStars(Facts f) {
  final tasks = f.tasks;
  if (tasks == null ||
      f.conflicted.contains(plainTasks) ||
      f.history.lostSince(plainTasks, f.week.end, {
        for (final task in tasks) task.id,
      }) ||
      tasks.any(
        (t) =>
            !f.history.createdFrom(plainTasks, t.id, f.week.end) &&
            f.history.unsure(plainTasks, t.id, f.week.end, _ever),
      )) {
    return _nothing;
  }
  final open = f.openAtClose;
  for (final task in open) {
    final stars = f.history.at<int>(
      plainTasks,
      task.id,
      f.week.end,
      task.stars,
      const {'PriorityChanged'},
      (e) => e.value as int,
    );
    if (!stars.known) return _nothing;
    if (stars.value! < _mostStars) return (found: [], measure: 0);
  }
  final n = open.length;
  return (
    found: [
      if (n >= 5)
        Observation(
          rule: 'task_stars',
          subject: 'open tasks',
          x: n.toDouble(),
          cap: 10,
          contrast: Contrast.always,
          evidence: ([for (final task in open) task.id]..sort()).join(' '),
          incidents: {'stars'},
          figures: {'n': n},
          fields: {'n': '$n'},
        ),
    ],
    measure: n.toDouble(),
  );
}

// MochaList

typedef _Rated = ({String id, String status, double? rating});

/// Every entry as it stood when the week closed, or null if that is unknown.
List<_Rated>? _shelf(Facts f) {
  final media = f.media, close = f.week.end;
  if (media == null ||
      f.conflicted.contains(mochaList) ||
      f.history.lostSince(mochaList, close, {for (final e in media) e.id})) {
    return null;
  }
  final result = <_Rated>[];
  for (final entry in media) {
    if (!DateTime.parse(entry.createdAt).isBefore(close) ||
        f.history.createdFrom(mochaList, entry.id, close)) {
      continue;
    }
    if (f.history.unsure(mochaList, entry.id, close, _ever)) return null;
    final rating = f.history.at<double>(
      mochaList,
      entry.id,
      close,
      entry.rating,
      const {'RatingChanged'},
      (e) => (e.value as num?)?.toDouble(),
    );
    final status = f.history.at<String>(
      mochaList,
      entry.id,
      close,
      entry.status.id,
      const {'StatusChanged', 'Created'},
      (e) => e.value as String,
    );
    if (!rating.known || !status.known) return null;
    result.add((id: entry.id, status: status.value!, rating: rating.value));
  }
  return result;
}

Findings _mediaRange(Facts f) {
  final rated = [
    for (final e in _shelf(f) ?? const <_Rated>[])
      if (e.rating != null) e,
  ];
  if (rated.length < 10) return _nothing;
  final scores = {for (final e in rated) e.rating!}.toList()..sort();
  final x = 11.0 - scores.length;
  return (
    found: [
      if (scores.length <= 2)
        Observation(
          rule: 'media_range',
          subject: 'ratings',
          x: x,
          cap: 11,
          contrast: Contrast.always,
          evidence: '${rated.length} rated ${scores.join(' ')}',
          incidents: {'range'},
          figures: {'n': rated.length, 'd': scores.length},
          fields: {'n': '${rated.length}', 'd': '${scores.length}'},
        ),
    ],
    measure: x,
  );
}

Findings _mediaDrop(Facts f) {
  final shelf = _shelf(f);
  if (shelf == null) return _nothing;
  // In half stars, so that the comparison below is between whole numbers.
  (int, int) group(String status) => shelf
      .where((e) => e.status == status && e.rating != null)
      .fold((0, 0), (t, e) => (t.$1 + (e.rating! * 2).round(), t.$2 + 1));
  final (drop, nDrop) = group('dropped');
  final (finish, nFinish) = group('finished');
  if (nDrop < 8 || nFinish < 8) return _nothing;
  final lead = drop * nFinish - finish * nDrop;
  final g = lead / (2 * nDrop * nFinish);
  final n = min(nDrop, nFinish);
  final fields = {
    'drop': decimalLabel(drop / nDrop / 2, 2),
    'finish': decimalLabel(finish / nFinish / 2, 2),
  };
  return (
    found: [
      if (lead >= nDrop * nFinish && fields['drop'] != fields['finish'])
        Observation(
          rule: 'media_drop',
          subject: 'ratings',
          x: g,
          cap: 1.5,
          contrast: Contrast.always,
          reliability: n / (n + 5),
          evidence: '$drop/$nDrop $finish/$nFinish',
          incidents: {'dropped against finished'},
          figures: {
            'dropped': nDrop,
            'finished': nFinish,
            'drop': drop / nDrop / 2,
            'finish': finish / nFinish / 2,
          },
          fields: fields,
        ),
    ],
    measure: max(0, g),
  );
}

Findings _mediaBurst(Facts f) {
  if (f.media == null || f.conflicted.contains(mochaList)) return _nothing;
  final added = f.additions.entries.toList()
    ..sort((a, b) {
      final order = a.value.compareTo(b.value);
      return order != 0 ? order : a.key.compareTo(b.key);
    });
  var best = const <MapEntry<String, DateTime>>[];
  for (var i = 0, j = 0; i < added.length; i++) {
    final end = added[i].value.add(const Duration(minutes: 10));
    while (j < added.length && added[j].value.isBefore(end)) {
      j++;
    }
    if (j - i > best.length) best = added.sublist(i, j);
  }
  final b = best.length;
  return (
    found: [
      if (b >= 5)
        Observation(
          rule: 'media_burst',
          subject: 'catalogue',
          x: b.toDouble(),
          cap: 10,
          contrast: Contrast.never,
          evidence: '${fullStamp(best.first.value)} $b',
          incidents: {for (final e in best) 'added ${e.key}'},
          figures: {'b': b, 'fromUtc': fullStamp(best.first.value)},
          fields: {'b': '$b'},
        ),
    ],
    measure: f.logged(mochaList) ? b.toDouble() : null,
  );
}

// Kronoblok

Findings _tagRun(Facts f) {
  final tags = f.tags;
  if (tags == null) return _nothing;
  final days = <String, List<Set<int>>>{};
  final seen = <int>{};
  for (final (d, day) in f.week.days.indexed) {
    for (var slot = 0; slot < 48; slot++) {
      final tag = f.slots[slotKey(day, slot)];
      if (tag == null) continue;
      seen.add(d);
      (days[tag] ??= List.generate(48, (_) => {}))[slot].add(d);
    }
  }
  final found = <Observation>[];
  var most = 0;
  for (final MapEntry(key: id, value: slots) in days.entries) {
    var slot = 0;
    for (var s = 1; s < 48; s++) {
      if (slots[s].length > slots[slot].length) slot = s;
    }
    final d = slots[slot].length;
    most = max(most, d);
    final name = tags[id]?.name;
    if (d < 5 || name == null) continue;
    final keys = [for (final i in slots[slot]) slotKey(f.week.days[i], slot)];
    found.add(
      Observation(
        rule: 'tag_run',
        subject: id,
        x: d.toDouble(),
        cap: 7,
        contrast: Contrast.never,
        evidence: keys.join(' '),
        incidents: {for (final key in keys) 'slot $key'},
        figures: {'d': d, 'slot': slot, 'daysObserved': seen.length},
        fields: {'tag': quotedName(name), 'time': slotTime(slot), 'd': '$d'},
      ),
    );
  }
  return (found: found, measure: seen.length == 7 ? most.toDouble() : null);
}

Findings _sleepRange(Facts f) {
  final sleep = f.sleepTag;
  if (sleep == null || f.tags == null) return _nothing;
  String? at(DateTime day, int slot) =>
      f.slots[slotKey(addDays(day, (slot / 48).floor()), slot % 48)];
  final nights = <int>[];
  final used = <String>{};
  for (final day in f.week.days) {
    // The night before [day], noon to noon, with nothing left blank.
    for (var slot = -24; slot < 24; slot++) {
      if (at(day, slot) == null) return _nothing;
    }
    // Whole episodes go to the day they end on.
    var longest = 0;
    for (var end = 1; end <= 48; end++) {
      if (at(day, end - 1) != sleep || at(day, end) == sleep) continue;
      var start = end - 1;
      while (at(day, start - 1) == sleep) {
        start--;
      }
      // One that runs into a blank may have been longer.
      if (at(day, start - 1) == null || at(day, end) == null) return _nothing;
      if (end - start > longest) longest = end - start;
      for (var s = start; s < end; s++) {
        used.add('slot ${slotKey(addDays(day, (s / 48).floor()), s % 48)}');
      }
    }
    if (longest == 0) return _nothing;
    nights.add(longest);
  }
  final total = nights.reduce((a, b) => a + b);
  final low = nights.reduce(min), high = nights.reduce(max);
  final x = (high - low) / 2;
  return (
    found: [
      // Half hours over seven nights: 7 to 9 hours is 98 to 126 of them.
      if (total >= 98 && total <= 126 && x >= 4 && low < 12 && high > 18)
        Observation(
          rule: 'sleep_range',
          subject: 'sleep',
          x: x,
          cap: 8,
          contrast: Contrast.always,
          evidence: nights.join(' '),
          incidents: used,
          figures: {
            'nights': [for (final night in nights) night / 2],
          },
          fields: {
            'mean': decimalLabel(total / 14, 1),
            'low': decimalLabel(low / 2, 1),
            'high': decimalLabel(high / 2, 1),
          },
        ),
    ],
    measure: x,
  );
}

Findings _sleepBooks(Facts f) {
  final sleep = f.sleepTag, media = f.media;
  if (sleep == null ||
      media == null ||
      f.tags == null ||
      !f.zoneReliable ||
      f.partial ||
      f.conflicted.contains(mochaList) ||
      // A title added and removed unseen would be missing from the total.
      f.history.gaps.any(
        (g) =>
            g.app == mochaList &&
            g.overlaps(f.week.start, f.week.end) &&
            g.ids.any((id) => !media.any((e) => e.id == id)),
      )) {
    return _nothing;
  }
  final asleep = <String>[], elsewhere = <String>[];
  for (final MapEntry(key: id, value: at) in f.additions.entries) {
    final wall = f.week.zone.wall(at);
    final tag = f.slots[slotKey(wall, wall.hour * 2 + wall.minute ~/ 30)];
    if (tag == null) return _nothing;
    (tag == sleep ? asleep : elsewhere).add(id);
  }
  final a = asleep.length, b = elsewhere.length;
  final x = a == 0 || b == 0 ? 0.0 : log(a / b) / ln2;
  return (
    found: [
      if (a >= 3 && b >= 1 && a > b)
        Observation(
          rule: 'sleep_books',
          subject: 'sleep',
          x: x,
          cap: 2,
          contrast: Contrast.always,
          evidence: ([...asleep..sort(), '/', ...elsewhere..sort()]).join(' '),
          incidents: {for (final id in f.additions.keys) 'added $id'},
          figures: {'a': a, 'b': b},
          fields: {'a': '$a', 'b': '$b'},
        ),
    ],
    measure: a == 0 || b == 0 ? null : max(0, x),
  );
}

// Daymark

/// "26 December", in English whatever the app is in.
String ukDate(DateTime day) => '${day.day} ${ukMonths[day.month - 1]}';
const ukMonths = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const ukWeekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// The dates that were there when the week closed.
List<Daymark>? _dates(Facts f) {
  if (f.daymark == null ||
      !f.daymarkCurrent ||
      f.conflicted.contains('Daymark')) {
    return null;
  }
  return [
    for (final entry in f.daymark!.entries)
      if (!entry.resettable &&
          !entry.archived &&
          DateTime.parse(entry.createdAt).isBefore(f.week.end))
        entry,
  ];
}

Findings _datePile(Facts f) {
  final dates = _dates(f);
  if (dates == null) return _nothing;
  DateTime? day;
  var pile = const <Daymark>[];
  for (final candidate in f.week.days) {
    final here = [
      for (final entry in dates)
        if (entry.occurrence(candidate) == candidate) entry,
    ];
    if (here.length > pile.length) (day, pile) = (candidate, here);
  }
  final k = pile.length;
  final ids = [for (final entry in pile) entry.id]..sort();
  return (
    found: [
      if (k >= 3)
        Observation(
          rule: 'date_pile',
          // The same dates meeting again is the same story.
          subject: nameId(ids.join(' ')),
          x: k.toDouble(),
          cap: 5,
          contrast: Contrast.never,
          evidence: '${ukDate(day!)} ${day.year} ${ids.join(' ')}',
          incidents: {for (final id in ids) 'falls $id $day'},
          figures: {'k': k},
          fields: {'date': ukDate(day), 'k': '$k'},
        ),
    ],
    measure: k.toDouble(),
  );
}

Findings _day100(Facts f) {
  final dates = _dates(f);
  if (dates == null) return _nothing;
  final found = [
    for (final entry in dates)
      if (entry.countFirstDay &&
          f.week.days.any((day) => entry.milestoneToday(day) == 100))
        Observation(
          rule: 'day_100',
          subject: entry.id,
          x: 1,
          cap: 1,
          contrast: Contrast.milestone,
          evidence: 'day 100 from ${entry.date}',
          incidents: {'day 100 ${entry.id}'},
          fields: {'title': quotedName(entry.title)},
        ),
  ];
  return (found: found, measure: found.isEmpty ? 0 : 1);
}

/// The times something resettable was done, oldest first, up to the close.
List<Occurrence> _records(Facts f, Daymark entry) =>
    entry.records.where((r) => r.at.isBefore(f.week.end)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));

Findings _lastRegular(Facts f) {
  if (f.daymark == null || f.conflicted.contains('Daymark')) return _nothing;
  final found = <Observation>[];
  for (final entry in f.daymark!.entries.where((e) => e.resettable)) {
    final all = _records(f, entry);
    if (all.length < 5) continue;
    final last = all.sublist(all.length - 5);
    if (!f.week.contains(last.last.at)) continue;
    final days = [for (final r in last) f.week.zone.day(r.at)];
    if (![
      for (var i = 1; i < 5; i++) daysBetween(days[i - 1], days[i]),
    ].every((gap) => gap == 7)) {
      continue;
    }
    found.add(
      Observation(
        rule: 'last_regular',
        subject: entry.id,
        x: 4,
        cap: 4,
        contrast: Contrast.never,
        evidence: [for (final r in last) stamp(r.at)].join(' '),
        incidents: {'record ${last.last.id}'},
        fields: {
          'title': quotedName(entry.title),
          'weekday': ukWeekdays[days.last.weekday - 1],
        },
      ),
    );
  }
  return (found: found, measure: found.isEmpty ? 0 : 4);
}

Findings _lastReturn(Facts f) {
  if (f.daymark == null || f.conflicted.contains('Daymark')) return _nothing;
  final found = <Observation>[];
  for (final entry in f.daymark!.entries.where((e) => e.resettable)) {
    final all = _records(f, entry);
    final i = all.indexWhere((r) => f.week.contains(r.at));
    if (i < 1) continue;
    final since = all[i - 1], back = all[i];
    final claim = f.archive.stories
        .where(
          (e) => e.$2.claims.any(
            (c) =>
                c['kind'] == 'gap' &&
                c['id'] == entry.id &&
                DateTime.tryParse('${c['sinceUtc']}') == since.at,
          ),
        )
        .firstOrNull;
    final g = daysBetween(f.week.zone.day(since.at), f.week.zone.day(back.at));
    if (claim == null || g < 30) continue;
    found.add(
      Observation(
        rule: 'last_return',
        subject: entry.id,
        x: g.toDouble(),
        cap: 60,
        contrast: Contrast.always,
        evidence: '${stamp(since.at)} ${stamp(back.at)}',
        incidents: {'record ${back.id}'},
        figures: {'g': g},
        followUp: claim.$1.key,
        fields: {'title': quotedName(entry.title), 'g': '$g'},
      ),
    );
  }
  return (found: found, measure: _most(found.map((o) => o.x)));
}

// Tally

Decimal _abs(Decimal value) => value.isNegative ? -value : value;
Decimal _sum(Iterable<Decimal> values) =>
    values.fold(Decimal.zero, (a, b) => a + b);

/// The week's surviving changes to each counter, oldest first.
Map<Counter, List<TallyChange>>? _changes(Facts f) =>
    f.tally == null || f.conflicted.contains('Tally')
    ? null
    : {
        for (final counter in f.tally!.counters)
          counter:
              counter.changes
                  .where((c) => !c.amount.isZero && f.week.contains(c.at))
                  .toList()
                ..sort((a, b) {
                  final order = a.at.compareTo(b.at);
                  return order != 0 ? order : a.id.compareTo(b.id);
                }),
      };

/// Twelve up, then twelve down, one at a time, and in that order for certain.
bool _upAndDown(List<TallyChange> changes) =>
    changes.length == 24 &&
    changes.take(12).every((c) => c.amount == Decimal.one) &&
    changes.skip(12).every((c) => c.amount == -Decimal.one) &&
    changes[11].at.isBefore(changes[12].at);

Findings _tallyZero(Facts f) {
  final all = _changes(f);
  if (all == null) return _nothing;
  final flat = {
    for (final entry in all.entries)
      if (entry.value.isNotEmpty &&
          _sum(entry.value.map((c) => c.amount)).isZero)
        entry.key: entry.value,
  };
  return (
    found: [
      for (final MapEntry(key: counter, value: changes) in flat.entries)
        if (changes.length >= 6)
          Observation(
            rule: 'tally_zero',
            subject: counter.id,
            x: changes.length.toDouble(),
            cap: 24,
            contrast: Contrast.always,
            evidence: changes.map((c) => c.id).join(' '),
            incidents: {for (final c in changes) 'change ${c.id}'},
            figures: {
              'n': changes.length,
              'gross': '${_sum(changes.map((c) => _abs(c.amount)))}',
            },
            cuts: () {
              final fields = {
                'counter': quotedName(counter.name),
                'n': '${changes.length}',
              };
              return _upAndDown(changes)
                  ? [
                      Cut('tally_zero.short', .5, fields),
                      Cut('tally_zero.long', 1, fields),
                    ]
                  : [Cut('tally_zero', 1, fields)];
            }(),
          ),
    ],
    measure: _most(flat.values.map((changes) => changes.length)),
  );
}

Findings _tallyUndo(Facts f) {
  final all = _changes(f);
  if (all == null) return _nothing;
  final found = <Observation>[];
  double? most;
  for (final MapEntry(key: counter, value: changes) in all.entries) {
    if (changes.length < 6) continue;
    final net = _sum(changes.map((c) => c.amount));
    final gross = _sum(changes.map((c) => _abs(c.amount)));
    // Told by tally_zero.
    if (net.isZero) continue;
    final x = 1 - double.parse('${_abs(net)}') / double.parse('$gross');
    most = max(most ?? 0, x);
    final tenfold = _sum(List.filled(10, _abs(net)));
    if (gross.compareTo(tenfold) < 0) continue;
    found.add(
      Observation(
        rule: 'tally_undo',
        subject: counter.id,
        x: x,
        cap: 1,
        contrast: Contrast.always,
        evidence: changes.map((c) => c.id).join(' '),
        incidents: {for (final c in changes) 'change ${c.id}'},
        figures: {'n': changes.length, 'gross': '$gross', 'net': '$net'},
        fields: {
          'counter': quotedName(counter.name),
          'gross': gross.label,
          'net': net.signed,
        },
      ),
    );
  }
  return (found: found, measure: most);
}

// Meigen

const _hour = Duration(hours: 1);

/// Every submission, oldest first. A deleted one still took its turn.
List<MeigenLine> _submissions(Facts f) =>
    f.meigen!.lines.toList()..sort((a, b) {
      final order = a.at.compareTo(b.at);
      return order != 0 ? order : a.id.compareTo(b.id);
    });

/// Whether the words are still the ones that were submitted.
bool _original(MeigenLine line) => !line.deleted && line.edited == null;

Findings _meigenRepeat(Facts f) {
  if (f.meigen == null || !f.quotes) return _nothing;
  final days = <String, Map<DateTime, List<String>>>{};
  for (final line in _submissions(f)) {
    if (!_original(line) || !f.week.contains(line.at)) continue;
    ((days[line.text.trim()] ??= {})[f.week.zone.day(line.at)] ??= []).add(
      line.id,
    );
  }
  return (
    found: [
      for (final MapEntry(key: text, value: dates) in days.entries)
        if (dates.length >= 3)
          Observation(
            rule: 'meigen_repeat',
            subject: nameId(text),
            x: dates.length.toDouble(),
            cap: 5,
            contrast: Contrast.never,
            evidence: dates.values.expand((ids) => ids).join(' '),
            incidents: {
              for (final id in dates.values.expand((ids) => ids)) 'line $id',
            },
            figures: {'d': dates.length},
            fields: {'quote': quotedLine(text), 'd': '${dates.length}'},
          ),
    ],
    measure: _most(days.values.map((dates) => dates.length)),
  );
}

const _farewells = {'last one', 'last one.', 'last one!'};

Findings _meigenLast(Facts f) {
  if (f.meigen == null || !f.quotes) return _nothing;
  final all = _submissions(f);
  final found = <Observation>[];
  for (final day in f.week.days) {
    final lines = all.where((l) => f.week.zone.day(l.at) == day).toList();
    if (lines.length != 3 || !lines.every(_original)) continue;
    final texts = {for (final line in lines) line.text.trim().toLowerCase()};
    if (texts.length != 1 || !_farewells.contains(texts.single)) continue;
    // Nothing came between them: these three are all the day has.
    final prompt = [
      for (var i = 1; i < 3; i++) lines[i].at.difference(lines[i - 1].at),
    ].every((gap) => gap == _hour);
    final fields = {'date': ukDate(day)};
    found.add(
      Observation(
        rule: 'meigen_last',
        subject: 'last one',
        x: 3,
        cap: 3,
        contrast: Contrast.always,
        evidence: [for (final line in lines) line.id].join(' '),
        incidents: {for (final line in lines) 'line ${line.id}'},
        cuts: [
          Cut('meigen_last', .5, fields),
          if (prompt) Cut('meigen_last.long', 1, fields),
        ],
      ),
    );
  }
  return (found: found, measure: found.isEmpty ? 0 : 3);
}

Findings _meigenClock(Facts f) {
  if (f.meigen == null) return _nothing;
  final all = _submissions(f);
  Duration? gap(int i) =>
      i < 1 || i >= all.length ? null : all[i].at.difference(all[i - 1].at);
  bool prompt(int i) {
    final wait = gap(i);
    return wait != null &&
        wait >= _hour &&
        wait <= const Duration(seconds: 3660);
  }

  // Closer than the app allows: two devices, apart.
  bool clash(int i) => (gap(i) ?? _hour) < _hour;

  var best = const <MeigenLine>[];
  for (var i = 0; i < all.length;) {
    if (!f.week.contains(all[i].at)) {
      i++;
      continue;
    }
    var end = i + 1;
    while (prompt(end) && f.week.contains(all[end].at)) {
      end++;
    }
    if (end - i > best.length && !clash(i) && !clash(end)) {
      best = all.sublist(i, end);
    }
    i = end;
  }
  final k = best.length;
  return (
    found: [
      if (k >= 4)
        Observation(
          rule: 'meigen_clock',
          subject: 'submissions',
          x: k.toDouble(),
          cap: 5,
          contrast: Contrast.never,
          evidence: [for (final line in best) line.id].join(' '),
          incidents: {for (final line in best) 'line ${line.id}'},
          figures: {'k': k},
          fields: {'k': '$k'},
        ),
    ],
    measure: k.toDouble(),
  );
}
