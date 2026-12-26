import 'dart:convert';
import '../../calendar.dart';
import '../../model.dart' show dayKey, newId;
import '../../theme.dart' show longWeekdays;

/// How often a date comes round, before [Daymark.every] stretches it.
enum Repeat {
  none('none', 'Never', ''),
  daily('daily', 'Daily', 'day'),
  weekly('weekly', 'Weekly', 'week'),
  monthly('monthly', 'Monthly', 'month'),
  yearly('yearly', 'Yearly', 'year');

  const Repeat(this.id, this.label, this.unit);
  final String id, label, unit;
}

/// What every count is shown in. One setting for the whole of Daymark.
enum CountUnit {
  seconds('Seconds'),
  minutes('Minutes'),
  hours('Hours'),
  days('Days'),
  weeks('Weeks'),
  years('Years');

  const CountUnit(this.label);
  final String label;

  static CountUnit parse(Object? id) =>
      values.where((unit) => unit.name == id).firstOrNull ?? days;
}

/// How one card shows its count.
enum CountStyle {
  number('Number'),
  bar('Bar'),
  blocks('Blocks');

  const CountStyle(this.label);
  final String label;

  static CountStyle parse(Object? id) =>
      values.where((style) => style.name == id).firstOrNull ?? number;
}

/// What a one-off date does once its day is over.
enum Afterwards {
  count('count', 'Count up'),
  archive('archive', 'Archive');

  const Afterwards(this.id, this.label);
  final String id, label;
}

/// 1000 as "1,000".
String grouped(int n) =>
    '$n'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');

/// How far away a daymark is, in the words shown on its card and widget.
class DayCount {
  const DayCount(this.big, this.small);

  /// "9" or "Today": the part to read at a glance.
  final String big;

  /// "days until"; may be empty.
  final String small;

  static const never = DayCount('Not yet', '');

  String get text => small.isEmpty
      ? big
      : big == 'Today'
      ? '$big · $small'
      : '$big $small';

  static String _named(int n, String unit) => n == 1 ? unit : '${unit}s';

  /// A date [offset] days from today: ahead when positive, past when negative.
  factory DayCount.date(int offset, {bool countFirstDay = false}) {
    if (offset == 0) return DayCount('Today', countFirstDay ? 'day 1' : '');
    if (offset > 0) {
      return countFirstDay
          ? DayCount(grouped(offset + 1), 'days, counting today')
          : DayCount.of(offset, 'day', until: true);
    }
    return countFirstDay
        ? DayCount('Day ${grouped(1 - offset)}', '')
        : DayCount.of(-offset, 'day', until: false);
  }

  /// "13 weeks 2 days until". Nothing left over is not mentioned.
  factory DayCount.of(
    int n,
    String unit, {
    required bool until,
    int days = 0,
  }) => DayCount(
    grouped(n),
    [
      _named(n, unit),
      if (days > 0) '$days ${_named(days, 'day')}',
      until ? 'until' : 'since',
    ].join(' '),
  );

  /// Whole weeks or years and the days left over. Less than one is in days.
  factory DayCount.long(DateTime today, DateTime day, CountUnit unit) {
    final until = day.isAfter(today);
    final from = until ? today : day, to = until ? day : today;
    final total = daysBetween(from, to);
    if (total == 0) return DayCount.date(0);
    if (unit == CountUnit.weeks && total >= 7) {
      return DayCount.of(total ~/ 7, 'week', until: until, days: total % 7);
    }
    if (unit == CountUnit.years) {
      DateTime after(int years) =>
          dayInMonth(from.year + years, from.month, from.day);
      var years = to.year - from.year;
      if (after(years).isAfter(to)) years--;
      if (years > 0) {
        return DayCount.of(
          years,
          'year',
          until: until,
          days: daysBetween(after(years), to),
        );
      }
    }
    return DayCount.date(until ? total : -total);
  }
}

/// One time something was done.
class Occurrence {
  const Occurrence({
    required this.id,
    required this.at,
    this.timed = true,
    this.extra = const {},
  });
  final String id;
  final DateTime at;

  /// False when only the day is known; [at] is then the middle of it.
  final bool timed;
  final Map<String, dynamic> extra;
  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'at': stamp(at),
    'timed': timed,
  };
  factory Occurrence.fromJson(Map<String, dynamic> value) => Occurrence(
    id: value['id'] as String,
    at: parseStamp(value['at']),
    timed: value['timed'] as bool? ?? true,
    extra: value,
  );
}

/// The average and longest time between consecutive occurrences. Null until
/// there are two of them. Next to one with no time of day, whole days count.
({Duration average, Duration longest})? intervals(Iterable<Occurrence> items) {
  final sorted = items.toList()..sort((a, b) => a.at.compareTo(b.at));
  if (sorted.length < 2) return null;
  var longest = Duration.zero, total = Duration.zero;
  for (var i = 1; i < sorted.length; i++) {
    final a = sorted[i - 1], b = sorted[i];
    var gap = b.at.difference(a.at);
    if (!a.timed || !b.timed) {
      gap = Duration(days: (gap.inMinutes / (24 * 60)).round());
    }
    total += gap;
    if (gap > longest) longest = gap;
  }
  return (average: total ~/ (sorted.length - 1), longest: longest);
}

typedef Milestone = ({int days, DateTime date});

/// 100, 200, 300, 500, 1,000, then every thousand.
int _nextMilestone(int after) {
  for (final days in const [100, 200, 300, 500, 1000]) {
    if (days > after) return days;
  }
  return (after ~/ 1000 + 1) * 1000;
}

/// What a bar or a row of blocks fills up between.
typedef Span = ({DateTime from, DateTime to});

class Daymark {
  const Daymark({
    required this.id,
    required this.title,
    required this.createdAt,
    this.date,
    this.resettable = false,
    this.note = '',
    this.countFirstDay = false,
    this.repeat = Repeat.none,
    this.every = 1,
    this.weekdays = const {},
    this.style = CountStyle.number,
    this.afterwards = Afterwards.count,
    this.records = const [],
    this.emoji = '',
    this.color,
    this.image,
    this.archived = false,
    this.extra = const {},
  });
  final String id, title, note, createdAt, emoji;

  /// The chosen date, and the anchor a repeating one is worked out from.
  /// Resetting moves it to that day. Only something resettable that was never
  /// done has none.
  final DateTime? date;

  /// Something done again and again: Reset starts the count over from today.
  final bool resettable;
  final bool countFirstDay, archived;
  final Repeat repeat;

  /// Every how many days, weeks, months or years it repeats.
  final int every;

  /// Which days of the week a weekly one falls on, Monday being 1. Empty for
  /// the date's own.
  final Set<int> weekdays;
  final CountStyle style;
  final Afterwards afterwards;
  final List<Occurrence> records;
  final int? color;

  /// A picture's path beside the Daymark file, such as `images/1f….jpg`.
  final String? image;
  final Map<String, dynamic> extra;

  Daymark copyWith({
    bool? archived,
    Afterwards? afterwards,
    List<Occurrence>? records,
    DateTime? Function()? date,
  }) => Daymark(
    id: id,
    title: title,
    note: note,
    createdAt: createdAt,
    date: date == null ? this.date : date(),
    resettable: resettable,
    countFirstDay: countFirstDay,
    repeat: repeat,
    every: every,
    weekdays: weekdays,
    style: style,
    afterwards: afterwards ?? this.afterwards,
    records: records ?? this.records,
    emoji: emoji,
    color: color,
    image: image,
    archived: archived ?? this.archived,
    extra: extra,
  );

  bool get repeats => !resettable && repeat != Repeat.none;

  /// The first day it falls on from [from] on, worked out from the original
  /// date every time, so a series from the 31st returns to the 31st after a
  /// short month.
  DateTime _next(DateTime from) {
    final anchor = date!;
    if (repeat == Repeat.weekly) {
      final days = weekdays.isEmpty ? {anchor.weekday} : weekdays;
      final monday = addDays(anchor, 1 - anchor.weekday);
      var day = from.isBefore(anchor) ? anchor : from;
      while (!days.contains(day.weekday) ||
          daysBetween(monday, day) ~/ 7 % every != 0) {
        day = addDays(day, 1);
      }
      return day;
    }
    if (!from.isAfter(anchor)) return anchor;
    if (repeat == Repeat.daily) {
      final gone = daysBetween(anchor, from);
      return addDays(anchor, (gone + every - 1) ~/ every * every);
    }
    final step = repeat == Repeat.monthly ? every : every * 12;
    final months = (from.year - anchor.year) * 12 + from.month - anchor.month;
    var steps = months ~/ step;
    DateTime at(int n) =>
        dayInMonth(anchor.year, anchor.month + n * step, anchor.day);
    while (at(steps).isBefore(from)) {
      steps++;
    }
    return at(steps);
  }

  /// The date to count to or from on [today]: the chosen one, or the next time
  /// a repeating one comes round.
  DateTime occurrence(DateTime today) => repeats ? _next(today) : date!;

  /// The time before [next] that a repeating one came round, if it did.
  DateTime? _previous(DateTime next) {
    var found = _next(date!);
    if (!found.isBefore(next)) return null;
    // Steps back far enough to land before it, then forward again.
    final reach = switch (repeat) {
      Repeat.daily => every,
      Repeat.weekly => every * 7,
      Repeat.monthly => every * 31,
      _ => every * 366,
    };
    final back = addDays(next, -reach - 1);
    if (back.isAfter(found)) found = _next(back);
    while (true) {
      final later = _next(addDays(found, 1));
      if (!later.isBefore(next)) return found;
      found = later;
    }
  }

  /// The latest occurrence, or null if there is none yet.
  Occurrence? get latest => records.isEmpty
      ? null
      : records.reduce((a, b) => b.at.isAfter(a.at) ? b : a);

  /// The day counted to or from, or null for something never done.
  DateTime? day(LocalClock clock) {
    if (date != null) return occurrence(clock.today());
    // Saved by 0.2.7, which kept only the records.
    final last = latest;
    if (last == null) return null;
    final day = dayOf(clock.local(last.at)), today = clock.today();
    // A clock that was wrong elsewhere must not put the last time ahead.
    return day.isAfter(today) ? today : day;
  }

  /// Days until this, negative once past, or null for something never done.
  int? offset(LocalClock clock) {
    final day = this.day(clock);
    return day == null ? null : daysBetween(clock.today(), day);
  }

  /// The exact moment counted to or from: the time of the last reset where it
  /// is known, otherwise the start of the day.
  DateTime moment(LocalClock clock) {
    final day = this.day(clock)!;
    final last = latest;
    if (resettable &&
        last != null &&
        last.timed &&
        !last.at.isAfter(clock.now()) &&
        // The day itself may differ by one after travelling.
        daysBetween(day, dayOf(clock.local(last.at))).abs() <= 1) {
      return last.at;
    }
    return clock.startOf(day);
  }

  DayCount count(LocalClock clock, [CountUnit unit = CountUnit.days]) {
    final day = this.day(clock);
    if (day == null) return DayCount.never;
    final today = clock.today();
    final offset = daysBetween(today, day);
    switch (unit) {
      case CountUnit.days:
        return DayCount.date(
          offset,
          countFirstDay: countFirstDay && !resettable,
        );
      case CountUnit.weeks || CountUnit.years:
        return DayCount.long(today, day, unit);
      case CountUnit.seconds || CountUnit.minutes || CountUnit.hours:
        // The day itself is not a moment to count from, unless it was reset
        // at a known time in it.
        final from = moment(clock);
        if (offset == 0 && (!resettable || from == clock.startOf(day))) {
          return DayCount.date(0);
        }
        final size = switch (unit) {
          CountUnit.seconds => 1000,
          CountUnit.minutes => 60 * 1000,
          _ => 3600 * 1000,
        };
        final gap = from.difference(clock.now()).inMilliseconds;
        final name = unit.name.substring(0, unit.name.length - 1);
        return gap > 0
            ? DayCount.of((gap / size).ceil(), name, until: true)
            : DayCount.of(-gap ~/ size, name, until: false);
    }
  }

  /// One repeat before [day], for a series that has only just begun.
  DateTime _stepBefore(DateTime day) => switch (repeat) {
    Repeat.daily => addDays(day, -every),
    Repeat.weekly => addDays(day, -7 * every),
    Repeat.monthly => dayInMonth(day.year, day.month - every, day.day),
    _ => dayInMonth(day.year - every, day.month, day.day),
  };

  /// What the bar runs between. Counting down, it starts one repeat earlier,
  /// or for a single date when the daymark was made. Counting up, it ends at the next
  /// milestone, or for something resettable after the usual time between.
  Span? span(LocalClock clock) {
    final day = this.day(clock);
    if (day == null) return null;
    final today = clock.today();
    if (day.isAfter(today) || (!resettable && day == today)) {
      final made = dayOf(clock.local(DateTime.parse(createdAt)));
      return (
        from: repeats
            ? _previous(day) ?? _stepBefore(day)
            : made.isBefore(today)
            ? made
            : today,
        to: day,
      );
    }
    final gone = daysBetween(day, today);
    final usual = resettable ? intervals(records) : null;
    final length = usual == null
        ? _nextMilestone(gone)
        : (usual.average.inMinutes / (24 * 60)).round();
    return (from: day, to: addDays(day, length < 1 ? 1 : length));
  }

  /// Whether it belongs under "Coming up" rather than "Looking back".
  bool ahead(LocalClock clock) {
    final days = offset(clock);
    return days != null && (days > 0 || days == 0 && !resettable);
  }

  /// How many blocks there are and how many are full: one for each day, up to
  /// [mostBlocks]; beyond that each stands for several.
  ({int filled, int total}) blocks(LocalClock clock) {
    final span = this.span(clock);
    if (span == null) return (filled: 0, total: 10);
    final length = daysBetween(span.from, span.to);
    if (length <= 0) return (filled: 1, total: 1);
    final total = length > mostBlocks ? mostBlocks : length;
    final gone = daysBetween(span.from, clock.today()).clamp(0, length);
    return (filled: gone * total ~/ length, total: total);
  }

  static const mostBlocks = 20;

  /// How full the bar is, from 0 to 1.
  double progress(LocalClock clock) {
    final span = this.span(clock);
    if (span == null) return 0;
    final day = this.day(clock)!;
    final from = day == span.from ? moment(clock) : clock.startOf(span.from);
    final length = clock.startOf(span.to).difference(from).inSeconds;
    if (length <= 0) return 1;
    return (clock.now().difference(from).inSeconds / length).clamp(0.0, 1.0);
  }

  /// "Every Sunday", "Every 2 weeks on Monday and Friday".
  String get repeatLabel {
    if (!repeats) return repeat.label;
    final often = every == 1
        ? 'Every ${repeat.unit}'
        : 'Every $every ${repeat.unit}s';
    if (repeat != Repeat.weekly) return often;
    final days = (weekdays.isEmpty ? {date!.weekday} : weekdays).toList()
      ..sort();
    if (days.length == 7 && every == 1) return 'Every day';
    final names = [for (final day in days) longWeekdays[day - 1]];
    final list = names.length == 1
        ? names.single
        : '${names.take(names.length - 1).join(', ')} and ${names.last}';
    return every == 1 ? 'Every $list' : '$often on $list';
  }

  /// Archived by hand, or a one-off date set to archive once its day is over.
  /// That second case is worked out, never written, so it needs no catching up
  /// after the app has been closed.
  bool isArchived(DateTime today) =>
      archived ||
      (!resettable &&
          repeat == Repeat.none &&
          afterwards == Afterwards.archive &&
          today.isAfter(date!));

  /// This entry back in the active list. One that its own setting would
  /// archive again straight away counts up instead.
  Daymark restored(DateTime today) {
    final next = copyWith(archived: false);
    return next.isArchived(today)
        ? next.copyWith(afterwards: Afterwards.count)
        : next;
  }

  /// Whether this counts up from a date, and so has milestones.
  bool countsUp(DateTime today) =>
      !resettable &&
      repeat == Repeat.none &&
      afterwards == Afterwards.count &&
      !today.isBefore(date!);

  int _counted(DateTime today) =>
      daysBetween(date!, today) + (countFirstDay ? 1 : 0);

  /// The milestone reached on [today] itself, if there is one.
  int? milestoneToday(DateTime today) {
    if (!countsUp(today)) return null;
    final days = _counted(today);
    return days > 0 && _nextMilestone(days - 1) == days ? days : null;
  }

  Milestone? nextMilestone(DateTime today) {
    if (!countsUp(today)) return null;
    final days = _nextMilestone(_counted(today));
    return (days: days, date: addDays(date!, countFirstDay ? days - 1 : days));
  }

  Map<String, dynamic> toJson() {
    final json = {
      ...extra,
      'id': id,
      // The name 0.2.7 gave to what is now called resettable.
      'kind': resettable ? 'last' : 'date',
      'title': title,
      'note': note,
      'emoji': emoji,
      'color': color,
      'image': image,
      'archived': archived,
      'createdAt': createdAt,
      'style': style.name,
      'date': date == null ? null : dayKey(date!),
    };
    if (!resettable) {
      json['countFirstDay'] = countFirstDay;
      json['repeat'] = repeat.id;
      json['every'] = every;
      json['weekdays'] = weekdays.toList()..sort();
      json['afterwards'] = afterwards.id;
    }
    if (resettable || records.isNotEmpty) {
      json['records'] = [for (final record in records) record.toJson()];
    }
    return json;
  }

  factory Daymark.fromJson(Map<String, dynamic> value) {
    final resettable = switch (value['kind']) {
      'date' => false,
      'last' => true,
      _ => throw const FormatException('Invalid entry'),
    };
    final entry = Daymark(
      id: value['id'] as String,
      title: value['title'] as String,
      createdAt: value['createdAt'] as String,
      note: value['note'] as String? ?? '',
      resettable: resettable,
      style: CountStyle.parse(value['style']),
      date: resettable && value['date'] == null
          ? null
          : parseDay(value['date'] as String),
      countFirstDay: value['countFirstDay'] as bool? ?? false,
      repeat: Repeat.values.firstWhere(
        (r) => r.id == (value['repeat'] ?? 'none'),
      ),
      every: value['every'] as int? ?? 1,
      weekdays: {
        for (final day in value['weekdays'] as List? ?? const []) day as int,
      },
      afterwards: Afterwards.values.firstWhere(
        (a) => a.id == (value['afterwards'] ?? 'count'),
      ),
      records: [
        for (final row in value['records'] as List? ?? const [])
          Occurrence.fromJson(Map<String, dynamic>.from(row as Map)),
      ],
      emoji: value['emoji'] as String? ?? '',
      color: value['color'] as int?,
      image: value['image'] as String?,
      archived: value['archived'] as bool? ?? false,
      extra: value,
    );
    if (entry.id.isEmpty ||
        entry.title.trim().isEmpty ||
        entry.every < 1 ||
        entry.weekdays.any((day) => day < 1 || day > 7) ||
        DateTime.tryParse(entry.createdAt) == null) {
      throw const FormatException('Invalid entry');
    }
    return entry;
  }
}

class DaymarkDocument {
  const DaymarkDocument({
    this.entries = const [],
    this.unit = CountUnit.days,
    this.extra = const {},
  });
  final List<Daymark> entries;
  final CountUnit unit;
  final Map<String, dynamic> extra;

  /// 0.2.7 wrote 1, which is read as it is. It would take a date repeating
  /// every other month for a monthly one, so it must not open 2.
  static const schema = 2;

  Daymark? find(String id) =>
      entries.where((entry) => entry.id == id).firstOrNull;

  DaymarkDocument withEntries(List<Daymark> next) =>
      DaymarkDocument(entries: next, unit: unit, extra: extra);
  DaymarkDocument withUnit(CountUnit next) =>
      DaymarkDocument(entries: entries, unit: next, extra: extra);

  /// Replaces the entry with this ID where it stands, or adds it at the end.
  DaymarkDocument put(Daymark entry) => withEntries([
    for (final existing in entries)
      if (existing.id == entry.id) entry else existing,
    if (find(entry.id) == null) entry,
  ]);

  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({...extra, 'schema': schema, 'app': 'daymark', 'revision': newId(), 'unit': unit.name, 'entries': entries})}\n';

  factory DaymarkDocument.decode(String source) {
    try {
      final value =
          jsonDecode(source.startsWith('\uFEFF') ? source.substring(1) : source)
              as Map<String, dynamic>;
      if (value['app'] != 'daymark' ||
          !const [1, schema].contains(value['schema'])) {
        throw const FormatException(
          'Unsupported Daymark file version. Update the app; the file has been preserved.',
        );
      }
      final entries = [
        for (final row in value['entries'] as List)
          Daymark.fromJson(Map<String, dynamic>.from(row as Map)),
      ];
      if (entries.map((entry) => entry.id).toSet().length != entries.length) {
        throw const FormatException('Duplicate identifiers');
      }
      return DaymarkDocument(
        entries: entries,
        unit: CountUnit.parse(value['unit']),
        extra: value,
      );
    } catch (e) {
      if (e is FormatException && e.message.startsWith('Unsupported')) rethrow;
      throw const FormatException(
        'Cannot read the Daymark file. It has been preserved.',
      );
    }
  }
}
