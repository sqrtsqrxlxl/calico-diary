import 'dart:math';

import 'model.dart';

/// How a journey is made. A mode this version does not know shows as [other]
/// and stays in the file as it was.
enum TravelMode {
  flight(24),
  train(48),
  bus(48),
  boat(72),
  car(48),
  other(72);

  const TravelMode(this.longest);

  /// The most hours one journey can take.
  final int longest;
}

/// One end of a journey: a name and how far ahead of UTC its clocks were.
class Place {
  const Place(this.offset, {this.name = '', this.zone});

  /// Empty for a time difference that was set by hand.
  final String name;
  final String? zone;

  /// Minutes ahead of UTC on the day.
  final int offset;

  Map<String, dynamic> toJson() => {
    if (name.isNotEmpty) 'name': name,
    'zone': ?zone,
    'offset': offset,
  };
  factory Place.fromJson(Map<String, dynamic> json) {
    final offset = json['offset'] as int;
    if (offset.abs() > 24 * 60) throw const FormatException();
    return Place(
      offset,
      name: json['name'] as String? ?? '',
      zone: json['zone'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Place &&
      other.name == name &&
      other.zone == zone &&
      other.offset == offset;
  @override
  int get hashCode => Object.hash(name, zone, offset);
}

/// Half-hours since 1970 on the wall, so a date and a slot are one number.
int wallSlot(DateTime day, int slot) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay *
        48 +
    slot;
int dayNumber(int wall) => (wall / 48).floor();
DateTime wallDay(int wall) {
  final day = DateTime.utc(1970, 1, 1 + dayNumber(wall));
  return DateTime(day.year, day.month, day.day);
}

String wallKey(int wall) => slotKey(wallDay(wall), wall % 48);

/// The reverse of [slotKey]. Refuses anything it would not have written.
int parseWallKey(String key) {
  final parts = key.split('/');
  final day = parts.length == 2 ? DateTime.tryParse(parts[0]) : null;
  final slot = parts.length == 2 ? int.tryParse(parts[1]) : null;
  if (day == null ||
      slot == null ||
      slot < 0 ||
      slot > 47 ||
      slotKey(day, slot) != key) {
    throw const FormatException();
  }
  return wallSlot(day, slot);
}

/// A journey between two clocks.
class Journey {
  const Journey({
    required this.id,
    required this.start,
    required this.from,
    this.to,
    this.mode = TravelMode.flight,
    this.minutes,
    this.aboard = const {},
    this.again = const {},
    this.extra = const {},
  });
  final String id;

  /// The [wallSlot] it leaves in, on the clock at [from].
  final int start;
  final Place from;

  /// Null while it has not been chosen, which means the same time as [from].
  final Place? to;
  final TravelMode mode;

  /// How long it takes, in half-hours' worth of minutes. Null until it is set
  /// up.
  final int? minutes;

  /// Tags on board, by half-hours since leaving.
  final Map<int, String> aboard;

  /// Tags after arriving, for the hours the clock had already shown before
  /// leaving. The journal's own slots hold the first time round.
  final Map<int, String> again;
  final Map<String, dynamic> extra;

  bool get ready => minutes != null;
  Place get end => to ?? from;
  int get shift => end.offset - from.offset;
  int get blocks => (minutes ?? 0) ~/ 30;

  /// The [wallSlot] that begins when it arrives, to the closest half-hour.
  int get arrival => start + ((minutes! + shift) / 30 + 0.5).floor();

  /// The arrival's own block, or the one before it: a landing at midnight
  /// belongs to the day that ends.
  int get landingDay => dayNumber(arrival - 1);

  /// When it leaves, in minutes since 1970 UTC.
  int get instant => start * 30 - from.offset;

  String get month => wallKey(start).substring(0, 7);
  String get key => '$month/$id';

  Journey copyWith({
    int? start,
    Place? from,
    Place? Function()? to,
    TravelMode? mode,
    int? Function()? minutes,
    Map<int, String>? aboard,
    Map<int, String>? again,
  }) => Journey(
    id: id,
    start: start ?? this.start,
    from: from ?? this.from,
    to: to == null ? this.to : to(),
    mode: mode ?? this.mode,
    minutes: minutes == null ? this.minutes : minutes(),
    aboard: aboard ?? this.aboard,
    again: again ?? this.again,
    extra: mode == null || mode == this.mode ? extra : {...extra, 'mode': null},
  );

  Map<String, dynamic> toJson() => {
    ...extra,
    'id': id,
    'start': wallKey(start),
    'mode': mode == TravelMode.other
        ? extra['mode'] as String? ?? mode.name
        : mode.name,
    'from': from.toJson(),
    'to': to?.toJson(),
    'minutes': minutes,
    'aboard': {for (final entry in aboard.entries) '${entry.key}': entry.value},
    'again': {
      for (final entry in again.entries) wallKey(entry.key): entry.value,
    },
  };

  factory Journey.fromJson(Map<String, dynamic> json) {
    final id = json['id'] as String, minutes = json['minutes'] as int?;
    if (!RegExp(r'^[a-f0-9]{32}$').hasMatch(id) ||
        (minutes != null &&
            (minutes < 30 || minutes > 7 * 24 * 60 || minutes % 30 != 0))) {
      throw const FormatException();
    }
    Map<String, dynamic> map(String key) =>
        Map<String, dynamic>.from(json[key] as Map? ?? const {});
    return Journey(
      id: id,
      start: parseWallKey(json['start'] as String),
      from: Place.fromJson(map('from')),
      to: json['to'] == null ? null : Place.fromJson(map('to')),
      mode:
          TravelMode.values.asNameMap()[json['mode'] as String] ??
          TravelMode.other,
      minutes: minutes,
      aboard: {
        for (final entry in map('aboard').entries)
          int.parse(entry.key): entry.value as String,
      },
      again: {
        for (final entry in map('again').entries)
          parseWallKey(entry.key): entry.value as String,
      },
      extra: json,
    );
  }
}

/// Where one block's tag is kept.
sealed class Cell {
  const Cell();
}

/// In the journal's own slots.
class SlotCell extends Cell {
  const SlotCell(this.wall);
  final int wall;
  @override
  bool operator ==(Object other) => other is SlotCell && other.wall == wall;
  @override
  int get hashCode => wall.hashCode;
}

/// With a journey: on board, or in hours that came round again after it.
class JourneyCell extends Cell {
  const JourneyCell(this.journey, this.index, {required this.aboard});
  final String journey;
  final int index;
  final bool aboard;
  @override
  bool operator ==(Object other) =>
      other is JourneyCell &&
      other.journey == journey &&
      other.index == index &&
      other.aboard == aboard;
  @override
  int get hashCode => Object.hash(journey, index, aboard);
}

/// A stretch of a page on one clock: the wall slots [from] up to [to]. [leg]
/// counts the journeys made before it.
class Stretch {
  const Stretch(this.leg, this.from, this.to);
  final int leg, from, to;
}

/// What one page of the day view shows. Usually that is one date. A date with
/// journeys runs on until the end of the date the last of them arrives on.
class DayPage {
  const DayPage({
    required this.day,
    required this.leg,
    required this.stretches,
    required this.journeys,
    this.waiting,
  });

  /// The date it starts on, after [leg] journeys.
  final DateTime day;
  final int leg;

  /// One more than there are [journeys], unless the last is not set up.
  final List<Stretch> stretches;
  final List<Journey> journeys;

  /// The journey that has to be set up before this page can be filled in.
  final Journey? waiting;

  DateTime get lastDay => journeys.isEmpty || !journeys.last.ready
      ? day
      : wallDay(journeys.last.landingDay * 48);

  /// The number of journeys made by the end of the page.
  int get lastLeg => leg + journeys.where((j) => j.ready).length;

  /// How many blocks long the page really is.
  int get length => journeys.isNotEmpty && !journeys.last.ready
      ? 48
      : stretches.fold(0, (sum, s) => sum + s.to - s.from) +
            journeys.fold(0, (sum, j) => sum + j.blocks);
}

/// The journeys in the order they were made, and the clocks they lead to.
class Itinerary {
  Itinerary(Iterable<Journey> all) : _all = all.toList() {
    final sorted = _all.toList()
      ..sort((a, b) {
        final order = a.instant.compareTo(b.instant);
        return order == 0 ? a.id.compareTo(b.id) : order;
      });
    for (final journey in sorted) {
      // One that leaves before the last arrives can only come from two devices
      // being edited apart. It is left out here and kept in the file.
      if (journeys.isNotEmpty && journey.start < journeys.last.arrival) {
        continue;
      }
      journeys.add(journey);
      _reached.add(
        _reached.isEmpty ? journey.start : max(_reached.last, journey.start),
      );
      // Nothing after this has a clock until it is set up.
      if (!journey.ready) break;
    }
  }

  final List<Journey> _all;
  final List<Journey> journeys = [];

  /// The latest the clock had shown by the time each journey left.
  final List<int> _reached = [];

  Journey? get waiting =>
      journeys.isNotEmpty && !journeys.last.ready ? journeys.last : null;
  int get _made => journeys.length - (waiting == null ? 0 : 1);

  /// The place whose clock is used after [leg] journeys, or null with none.
  Place? placeAt(int leg) => journeys.isEmpty
      ? null
      : leg == 0
      ? journeys.first.from
      : journeys[leg - 1].end;

  /// Where the tag of a wall slot is kept after [leg] journeys.
  Cell cellAt(int leg, int wall) => leg > 0 && wall < _reached[leg - 1]
      ? JourneyCell(journeys[leg - 1].id, wall, aboard: false)
      : SlotCell(wall);

  DayPage page(DateTime day, int leg) {
    leg = leg.clamp(0, _made);
    final opened = wallSlot(day, 0);
    var from = leg == 0 ? opened : max(opened, journeys[leg - 1].arrival);
    var last = dayNumber(opened);
    final stretches = <Stretch>[], made = <Journey>[];
    var i = leg;
    for (; i < journeys.length; i++) {
      final next = journeys[i];
      if (next.start >= (last + 1) * 48 || next.start < from) break;
      stretches.add(Stretch(i, from, next.start));
      made.add(next);
      if (!next.ready) {
        return DayPage(
          day: day,
          leg: leg,
          stretches: stretches,
          journeys: made,
        );
      }
      from = next.arrival;
      last = next.landingDay;
    }
    stretches.add(Stretch(i, from, max(from, (last + 1) * 48)));
    return DayPage(
      day: day,
      leg: leg,
      stretches: stretches,
      journeys: made,
      waiting:
          i < journeys.length && !journeys[i].ready && journeys[i].start < from
          ? journeys[i]
          : null,
    );
  }

  /// The page for a date. A date that came round twice opens the later one,
  /// and one that was skipped opens the journey that skipped it.
  DayPage open(DateTime day) {
    final number = dayNumber(wallSlot(day, 0));
    for (var leg = _made; leg > 0; leg--) {
      final landed = journeys[leg - 1].landingDay;
      if (number > landed) return page(day, leg);
      if (number == landed || number > dayNumber(journeys[leg - 1].start)) {
        return _travelling(leg - 1);
      }
    }
    return page(day, 0);
  }

  /// The page that [index] is made on.
  DayPage _travelling(int index) {
    while (index > 0 &&
        dayNumber(journeys[index].start) == journeys[index - 1].landingDay) {
      index--;
    }
    return page(wallDay(journeys[index].start), index);
  }

  /// What has to be saved with [journey] so that each one still leaves from
  /// where the last arrived. It has to be in the itinerary already.
  List<Journey> linked(
    Journey journey, {
    required Place Function(Place, int wall) on,
    bool removing = false,
  }) {
    final i = journeys.indexWhere((j) => j.id == journey.id);
    if (i < 0) return [if (!removing) journey];
    final old = journeys[i];
    final next = Itinerary(
      _all.where((j) => j.id != journey.id),
    ).journeys.elementAtOrNull(i);
    final reached = removing ? old.from : journey.end;
    Journey? after;
    if (next != null && (removing || journey.ready)) {
      final from = on(reached, next.start);
      // A destination given only as a difference keeps the difference.
      if (from != next.from) {
        after = next.copyWith(
          from: from,
          to: () => next.to == null || next.to!.name.isNotEmpty
              ? next.to
              : Place(from.offset + next.shift),
        );
      }
    }
    return [
      if (i > 0 && !removing && journey.from != old.from)
        journeys[i - 1].copyWith(
          to: () => on(journey.from, journeys[i - 1].start),
        ),
      if (!removing) journey,
      ?after,
    ];
  }

  /// Whether every journey still has room once [changed] are saved.
  bool fits(List<Journey> changed, String id) {
    final ids = {for (final journey in changed) journey.id};
    final others = _all.where((j) => !ids.contains(j.id));
    final plan = Itinerary([...others, ...changed]);
    final at = plan.journeys.indexWhere((j) => j.id == id);
    if (at < 0 || at != journeys.indexWhere((j) => j.id == id)) return false;
    return !plan.journeys[at].ready ||
        plan.journeys.length >
            Itinerary(_all.where((j) => j.id != id)).journeys.length;
  }

  /// The page that a journey is on.
  DayPage? pageOf(String id) {
    final index = journeys.indexWhere((journey) => journey.id == id);
    return index < 0 ? null : _travelling(index);
  }

  DayPage next(DayPage now) => page(shiftDay(now.lastDay, 1), now.lastLeg);

  DayPage previous(DayPage now) {
    final day = shiftDay(now.day, -1);
    return now.leg > 0 &&
            dayNumber(wallSlot(day, 0)) <= journeys[now.leg - 1].landingDay
        ? _travelling(now.leg - 1)
        : page(day, now.leg);
  }

  /// Whether the journal's own slot was ever lived through: a journey east
  /// jumps over some of them.
  bool lived(int wall) {
    var from = -1 << 40;
    for (var i = 0; i < journeys.length; i++) {
      if (wall >= from && wall < journeys[i].start) return true;
      // Until it is set up nothing is known to have been skipped.
      if (!journeys[i].ready) return true;
      from = max(_reached[i], journeys[i].arrival);
    }
    return wall >= from;
  }

  /// The journey that a slot falls within, if the clock jumped over it.
  Journey? over(int wall) => journeys
      .where((j) => j.ready && wall >= j.start && wall < j.arrival)
      .firstOrNull;
}
