import 'package:timezone/data/latest.dart' as data;
import 'package:timezone/timezone.dart' as tz;

import '../calendar.dart';

/// The one time zone a diary's weeks are reckoned in, whichever device reads
/// it and wherever that device is.
class ReportingZone {
  ReportingZone(this.name) : _location = _find(name);
  final String name;
  final tz.Location _location;

  static bool _ready = false;
  static tz.Location _find(String name) {
    if (!_ready) {
      data.initializeTimeZones();
      _ready = true;
    }
    return name == 'UTC' ? tz.UTC : tz.getLocation(name);
  }

  Duration offset(DateTime instant) =>
      _location.timeZone(instant.toUtc().millisecondsSinceEpoch).offset;

  /// The wall-clock time of an instant, held as if it were UTC.
  DateTime wall(DateTime instant) => instant.toUtc().add(offset(instant));

  /// The calendar date an instant falls on.
  DateTime day(DateTime instant) => dayOf(wall(instant));

  /// The instant a calendar date begins.
  DateTime startOf(DateTime day) => DateTime.fromMillisecondsSinceEpoch(
    tz.TZDateTime(
      _location,
      day.year,
      day.month,
      day.day,
    ).millisecondsSinceEpoch,
    isUtc: true,
  );

  /// The zone this device keeps, recognised by its clock: the first one whose
  /// offsets agree with the device's through the past two years and the coming
  /// one. Zones that agree that far reckon the same weeks.
  factory ReportingZone.device(
    DateTime now, [
    Duration Function(DateTime instant)? offset,
  ]) {
    _find('UTC');
    final here = offset ?? (instant) => instant.toLocal().timeZoneOffset;
    final samples = [
      for (var i = -104; i <= 52; i++) now.toUtc().add(Duration(days: 7 * i)),
    ];
    bool fits(String name) {
      final zone = ReportingZone(name);
      return samples.every((at) => zone.offset(at) == here(at));
    }

    const usual = [
      'Europe/London',
      'Asia/Shanghai',
      'Asia/Tokyo',
      'Europe/Paris',
      'America/New_York',
      'America/Chicago',
      'America/Los_Angeles',
    ];
    final others = tz.timeZoneDatabase.locations.keys.toList()..sort();
    for (final name in [...usual, ...others]) {
      if (tz.timeZoneDatabase.locations.containsKey(name) && fits(name)) {
        return ReportingZone(name);
      }
    }
    return ReportingZone('UTC');
  }
}

/// Monday 00:00 to the next Monday 00:00 in the reporting zone.
class Week {
  Week(this.monday, this.zone)
    : start = zone.startOf(monday),
      end = zone.startOf(addDays(monday, 7));

  /// The week an instant falls in.
  factory Week.of(DateTime instant, ReportingZone zone) {
    final day = zone.day(instant);
    return Week(addDays(day, 1 - day.weekday), zone);
  }
  final DateTime monday;
  final ReportingZone zone;
  final DateTime start, end;
  DateTime get sunday => addDays(monday, 6);
  Week get next => Week(addDays(monday, 7), zone);
  bool contains(DateTime at) => !at.isBefore(start) && at.isBefore(end);
  List<DateTime> get days => [for (var i = 0; i < 7; i++) addDays(monday, i)];
}
