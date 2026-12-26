import 'model.dart' show dayKey;
import 'l10n/l10n.dart';

/// What time it is, and how an instant reads on the wall here. Tests supply
/// their own to stand in for any time zone.
class LocalClock {
  const LocalClock();
  DateTime now() => DateTime.now();

  /// The local wall-clock time of an instant.
  DateTime local(DateTime instant) => instant.toLocal();
  DateTime today() => dayOf(local(now()));

  /// How many minutes ahead of UTC the clocks here are at [instant].
  int offsetAt(DateTime instant) {
    final here = local(instant), utc = instant.toUtc();
    return DateTime.utc(
      here.year,
      here.month,
      here.day,
      here.hour,
      here.minute,
      here.second,
      here.millisecond,
      here.microsecond,
    ).difference(utc).inMinutes;
  }

  /// The instant a calendar [day] begins here, [hour] hours into it.
  DateTime startOf(DateTime day, [int hour = 0]) =>
      instantOf(DateTime.utc(day.year, day.month, day.day, hour));

  /// The instant the clocks here read [wall], which is held as if it were UTC.
  DateTime instantOf(DateTime wall) {
    var instant = wall;
    // The second pass is for a change of clocks in between. Where the clocks
    // skip this very time, the third goes to the moment they jump.
    for (var i = 0; i < 3; i++) {
      final here = local(instant);
      final shown = DateTime.utc(
        here.year,
        here.month,
        here.day,
        here.hour,
        here.minute,
        here.second,
        here.millisecond,
      );
      if (i == 2 && !shown.isBefore(wall)) break;
      instant = instant.add(wall.difference(shown));
    }
    return instant;
  }
}

/// A calendar date with no time or zone, held as midnight UTC so that the
/// number of days between two of them is always whole, even across a 23- or
/// 25-hour day.
DateTime dayOf(DateTime wall) => DateTime.utc(wall.year, wall.month, wall.day);

DateTime addDays(DateTime day, int days) =>
    DateTime.utc(day.year, day.month, day.day + days);

int daysBetween(DateTime from, DateTime to) => to.difference(from).inDays;

/// Reads "2027-01-04", refusing dates that do not exist.
DateTime parseDay(String text) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) throw FormatException(tr.sharedInvalidDate);
  final day = DateTime.utc(
    int.parse(match[1]!),
    int.parse(match[2]!),
    int.parse(match[3]!),
  );
  if (dayKey(day) != text) throw FormatException(tr.sharedInvalidDate);
  return day;
}

/// [day] of a month, or that month's last day when it is shorter. [month] may
/// run past December.
DateTime dayInMonth(int year, int month, int day) {
  final last = DateTime.utc(year, month + 1, 0);
  return day > last.day ? last : DateTime.utc(last.year, last.month, day);
}

/// A file from a later calico, which is left alone.
class NewerFile extends FormatException {
  const NewerFile(super.message);
}

/// An instant as it is written to files: UTC, to the millisecond.
String stamp(DateTime instant) => DateTime.fromMillisecondsSinceEpoch(
  instant.millisecondsSinceEpoch,
  isUtc: true,
).toIso8601String();

DateTime parseStamp(Object? text) {
  final value = DateTime.parse(text as String);
  if (!value.isUtc) throw FormatException(tr.sharedInvalidTimestamp);
  return value;
}

/// "5 days", "2 d 6 h", "6 h 30 min".
String durationLabel(Duration value) {
  final minutes = (value.inSeconds / 60).round();
  final days = minutes ~/ (24 * 60);
  final hours = minutes % (24 * 60) ~/ 60, rest = minutes % 60;
  if (days > 0) {
    // Rounded to the hour here, so the parts have to be worked out together.
    final total = (minutes / 60).round();
    final d = total ~/ 24, h = total % 24;
    return h == 0
        ? tr.daymarkDayCount(n: d)
        : tr.durationMixed(days: '$d', hours: '$h');
  }
  if (hours > 0) {
    return rest == 0
        ? tr.sharedH(hours: '$hours')
        : tr.durationHoursMinutes(hours: '$hours', minutes: '$rest');
  }
  return tr.sharedMin(minutes: '$rest');
}
