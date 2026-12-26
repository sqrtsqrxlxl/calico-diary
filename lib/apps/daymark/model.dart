import 'dart:convert';
import '../../calendar.dart';
import '../../model.dart' show dayKey, newId;

/// What a daymark counts from: a date on the calendar, or the last time you
/// did something. Everything else about the two is the same.
enum DaymarkKind {
  date('date'),
  last('last');

  const DaymarkKind(this.id);
  final String id;
}

enum Repeat {
  none('none', 'Never'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const Repeat(this.id, this.label);
  final String id, label;
}

/// What a one-off date does once its day is over.
enum Afterwards {
  count('count', 'Count up'),
  archive('archive', 'Archive');

  const Afterwards(this.id, this.label);
  final String id, label;
}

/// How far away a daymark is, in the words shown on its card and widget.
class DayCount {
  const DayCount(this.big, this.small);

  /// "9" or "Today": the part to read at a glance.
  final String big;

  /// "days left"; may be empty.
  final String small;

  String get text => small.isEmpty
      ? big
      : big == 'Today'
      ? '$big · $small'
      : '$big $small';

  static String _days(int n) => n == 1 ? 'day' : 'days';

  /// A date [offset] days from today: ahead when positive, past when negative.
  factory DayCount.date(int offset, {bool countFirstDay = false}) {
    if (offset == 0) return DayCount('Today', countFirstDay ? 'day 1' : '');
    if (offset > 0) {
      return countFirstDay
          ? DayCount('${offset + 1}', 'days, counting today')
          : DayCount('$offset', '${_days(offset)} left');
    }
    return countFirstDay
        ? DayCount('Day ${1 - offset}', '')
        : DayCount('${-offset}', '${_days(-offset)} ago');
  }

  /// Something last done [elapsed] days ago, or never when null.
  factory DayCount.last(int? elapsed) => elapsed == null
      ? const DayCount('Not yet', '')
      : DayCount.date(elapsed <= 0 ? 0 : -elapsed);
}

/// One time something was done.
class Occurrence {
  const Occurrence({required this.id, required this.at, this.extra = const {}});
  final String id;
  final DateTime at;
  final Map<String, dynamic> extra;
  Map<String, dynamic> toJson() => {...extra, 'id': id, 'at': stamp(at)};
  factory Occurrence.fromJson(Map<String, dynamic> value) => Occurrence(
    id: value['id'] as String,
    at: parseStamp(value['at']),
    extra: value,
  );
}

/// The average and longest time between consecutive occurrences. Null until
/// there are two of them.
({Duration average, Duration longest})? intervals(Iterable<Occurrence> items) {
  final times = [for (final item in items) item.at]..sort();
  if (times.length < 2) return null;
  var longest = Duration.zero;
  for (var i = 1; i < times.length; i++) {
    final gap = times[i].difference(times[i - 1]);
    if (gap > longest) longest = gap;
  }
  return (
    average: times.last.difference(times.first) ~/ (times.length - 1),
    longest: longest,
  );
}

typedef Milestone = ({int days, DateTime date});

/// 100, 200, 300, 500, 1,000, then every thousand.
int _nextMilestone(int after) {
  for (final days in const [100, 200, 300, 500, 1000]) {
    if (days > after) return days;
  }
  return (after ~/ 1000 + 1) * 1000;
}

class Daymark {
  const Daymark({
    required this.id,
    required this.title,
    required this.createdAt,
    this.kind = DaymarkKind.date,
    this.date,
    this.countFirstDay = false,
    this.repeat = Repeat.none,
    this.afterwards = Afterwards.count,
    this.records = const [],
    this.emoji = '',
    this.color,
    this.image,
    this.archived = false,
    this.extra = const {},
  });
  final String id, title, createdAt, emoji;
  final DaymarkKind kind;

  /// The chosen date, and the anchor a repeating one is worked out from.
  final DateTime? date;
  final bool countFirstDay, archived;
  final Repeat repeat;
  final Afterwards afterwards;
  final List<Occurrence> records;
  final int? color;

  /// A picture's path beside the Daymark file, such as `images/1f….jpg`.
  final String? image;
  final Map<String, dynamic> extra;

  bool get isDate => kind == DaymarkKind.date;

  Daymark copyWith({
    bool? archived,
    Afterwards? afterwards,
    List<Occurrence>? records,
  }) => Daymark(
    id: id,
    title: title,
    createdAt: createdAt,
    kind: kind,
    date: date,
    countFirstDay: countFirstDay,
    repeat: repeat,
    afterwards: afterwards ?? this.afterwards,
    records: records ?? this.records,
    emoji: emoji,
    color: color,
    image: image,
    archived: archived ?? this.archived,
    extra: extra,
  );

  /// The date to show on [today]: the chosen one, or the next time a
  /// repeating one comes round. Worked out from the original date every time,
  /// so a series from the 31st returns to the 31st after a short month.
  DateTime occurrence(DateTime today) {
    final anchor = date!;
    if (repeat == Repeat.none || !anchor.isBefore(today)) return anchor;
    final step = repeat == Repeat.monthly ? 1 : 12;
    final months = (today.year - anchor.year) * 12 + today.month - anchor.month;
    var steps = months ~/ step;
    DateTime at(int n) =>
        dayInMonth(anchor.year, anchor.month + n * step, anchor.day);
    while (at(steps).isBefore(today)) {
      steps++;
    }
    return at(steps);
  }

  /// The latest occurrence, or null if there is none yet.
  Occurrence? get latest => records.isEmpty
      ? null
      : records.reduce((a, b) => b.at.isAfter(a.at) ? b : a);

  /// Days until this (negative once past), or null with nothing recorded yet.
  int? offset(LocalClock clock) {
    final today = clock.today();
    if (isDate) return daysBetween(today, occurrence(today));
    final last = latest;
    if (last == null) return null;
    // A clock that was wrong elsewhere must not put the last time ahead.
    final days = daysBetween(today, dayOf(clock.local(last.at)));
    return days > 0 ? 0 : days;
  }

  DayCount count(LocalClock clock) {
    final days = offset(clock);
    return isDate
        ? DayCount.date(days!, countFirstDay: countFirstDay)
        : DayCount.last(days == null ? null : -days);
  }

  /// Archived by hand, or a one-off date set to archive once its day is over.
  /// That second case is worked out, never written, so it needs no catching up
  /// after the app has been closed.
  bool isArchived(DateTime today) =>
      archived ||
      (isDate &&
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
      isDate &&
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
      'kind': kind.id,
      'title': title,
      'emoji': emoji,
      'color': color,
      'image': image,
      'archived': archived,
      'createdAt': createdAt,
    };
    if (isDate) {
      json['date'] = dayKey(date!);
      json['countFirstDay'] = countFirstDay;
      json['repeat'] = repeat.id;
      json['afterwards'] = afterwards.id;
    } else {
      json['records'] = [for (final record in records) record.toJson()];
    }
    return json;
  }

  factory Daymark.fromJson(Map<String, dynamic> value) {
    final kind = DaymarkKind.values.firstWhere((k) => k.id == value['kind']);
    final isDate = kind == DaymarkKind.date;
    final entry = Daymark(
      id: value['id'] as String,
      title: value['title'] as String,
      createdAt: value['createdAt'] as String,
      kind: kind,
      date: isDate ? parseDay(value['date'] as String) : null,
      countFirstDay: value['countFirstDay'] as bool? ?? false,
      repeat: Repeat.values.firstWhere(
        (r) => r.id == (value['repeat'] ?? 'none'),
      ),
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
        DateTime.tryParse(entry.createdAt) == null) {
      throw const FormatException('Invalid entry');
    }
    return entry;
  }
}

class DaymarkDocument {
  const DaymarkDocument({this.entries = const [], this.extra = const {}});
  final List<Daymark> entries;
  final Map<String, dynamic> extra;
  static const schema = 1;

  Daymark? find(String id) =>
      entries.where((entry) => entry.id == id).firstOrNull;

  DaymarkDocument withEntries(List<Daymark> next) =>
      DaymarkDocument(entries: next, extra: extra);

  /// Replaces the entry with this ID where it stands, or adds it at the end.
  DaymarkDocument put(Daymark entry) => withEntries([
    for (final existing in entries)
      if (existing.id == entry.id) entry else existing,
    if (find(entry.id) == null) entry,
  ]);

  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({...extra, 'schema': schema, 'app': 'daymark', 'revision': newId(), 'entries': entries})}\n';

  factory DaymarkDocument.decode(String source) {
    try {
      final value =
          jsonDecode(source.startsWith('\uFEFF') ? source.substring(1) : source)
              as Map<String, dynamic>;
      if (value['app'] != 'daymark' || value['schema'] != schema) {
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
      return DaymarkDocument(entries: entries, extra: value);
    } catch (e) {
      if (e is FormatException && e.message.startsWith('Unsupported')) rethrow;
      throw const FormatException(
        'Cannot read the Daymark file. It has been preserved.',
      );
    }
  }
}
