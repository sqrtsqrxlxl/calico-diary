import 'dart:convert';

import 'package:calico/journey.dart';
import 'package:calico/model.dart';
import 'package:calico/storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_directory.dart';

const london = Place(0, name: 'London'), tokyo = Place(540, name: 'Tokyo');
const la = Place(-480, name: 'Los Angeles');
const honolulu = Place(-600, name: 'Honolulu');
const kathmandu = Place(345, name: 'Kathmandu');
const auckland = Place(780, name: 'Auckland');
const badajoz = Place(60, name: 'Badajoz'), elvas = Place(0, name: 'Elvas');

final sat = DateTime(2026, 12, 26), sun = DateTime(2026, 12, 27);

Journey trip(
  int n,
  DateTime day,
  int slot,
  Place from,
  Place? to,
  double? hours,
) => Journey(
  id: '$n' * 32,
  start: wallSlot(day, slot),
  from: from,
  to: to,
  minutes: hours == null ? null : (hours * 60).round(),
);

/// A page as "26:0-24 | 26:30-48", the dates and slots of its stretches.
String shape(DayPage page) => page.stretches
    .map((s) {
      final from = wallKey(s.from).substring(8), to = s.to - s.from;
      return '$from+$to';
    })
    .join(' | ');

void main() {
  test('west: a longer day, with no hour shown twice', () {
    final plan = Itinerary([trip(1, sat, 24, london, la, 11)]);
    final page = plan.open(sat);
    expect(shape(page), '26/00+24 | 26/30+18');
    expect(page.length, 64);
    expect(plan.cellAt(1, wallSlot(sat, 30)), SlotCell(wallSlot(sat, 30)));
    final after = plan.next(page);
    expect((after.day, after.leg), (sun, 1));
    expect(plan.placeAt(after.leg), la);
    expect(shape(plan.previous(after)), shape(page));
    expect(
      (plan.previous(page).day, plan.previous(page).leg),
      (DateTime(2026, 12, 25), 0),
    );
  });

  test('landing the next day', () {
    final plan = Itinerary([trip(1, sat, 38, london, tokyo, 14)]);
    final page = plan.open(sat);
    expect(shape(page), '26/00+38 | 27/36+12');
    expect(page.lastDay, sun);
    expect(shape(plan.open(sun)), shape(page));
    expect(plan.lived(wallSlot(sun, 0)), false);
    expect(plan.lived(wallSlot(sun, 36)), true);
  });

  test('landing before leaving keeps both times round', () {
    final plan = Itinerary([trip(1, sat, 42, tokyo, honolulu, 7.5)]);
    expect(shape(plan.open(sat)), '26/00+42 | 26/19+29');
    expect(plan.open(sat).length, 86);
    expect(
      plan.cellAt(1, wallSlot(sat, 41)),
      JourneyCell('1' * 32, wallSlot(sat, 41), aboard: false),
    );
    expect(plan.cellAt(1, wallSlot(sat, 42)), SlotCell(wallSlot(sat, 42)));
  });

  test('landing on the day before, then the same date again', () {
    final plan = Itinerary([trip(1, sun, 1, tokyo, honolulu, 7.5)]);
    final page = plan.open(sun);
    expect(page.leg, 1, reason: 'the later 27th');
    final travel = plan.previous(page);
    expect(shape(travel), '27/00+1 | 26/26+22');
    expect(travel.lastDay, sat);
    final before = plan.previous(travel);
    expect((before.day, before.leg), (sat, 0));
    expect(plan.next(before).leg, 0);
    expect(plan.next(travel).leg, 1);
    expect(plan.cellAt(1, wallSlot(sun, 0)), isA<JourneyCell>());
    expect(plan.cellAt(1, wallSlot(sun, 1)), isA<SlotCell>());
  });

  test('a date that is skipped opens the journey over it', () {
    final plan = Itinerary([trip(1, sat, 44, la, auckland, 13)]);
    final page = plan.open(sat);
    expect(page.lastDay, DateTime(2026, 12, 28));
    expect(shape(plan.open(sun)), shape(page));
  });

  test('quarter-hour zones land on the closest half-hour', () {
    // 12:00 + 8 h 30 + 5 h 45 = 02:15, which is as near to 02:30 as to 02:00.
    expect(
      wallKey(trip(1, sat, 24, london, kathmandu, 8.5).arrival),
      '2026-12-27/05',
    );
    expect(
      wallKey(trip(1, sat, 24, kathmandu, london, 8.5).arrival),
      '2026-12-26/30',
    );
  });

  test('over a border for half an hour, and back', () {
    final plan = Itinerary([
      trip(1, sat, 24, badajoz, elvas, .5),
      trip(2, sat, 26, elvas, badajoz, .5),
    ]);
    final page = plan.open(sat);
    expect(shape(page), '26/00+24 | 26/23+3 | 26/29+19');
    expect(page.length, 48);
    expect(plan.cellAt(1, wallSlot(sat, 23)), isA<JourneyCell>());
    expect(plan.cellAt(1, wallSlot(sat, 24)), isA<SlotCell>());
  });

  test('hopping over the line all day never shares a block', () {
    final all = <Journey>[];
    var at = wallSlot(sat, 16);
    for (var i = 0; i < 9; i++) {
      final hop = trip(
        i + 1,
        wallDay(at),
        at % 48,
        i.isEven ? badajoz : elvas,
        i.isEven ? elvas : badajoz,
        .5,
      );
      all.add(hop);
      at = hop.arrival + 1;
    }
    final plan = Itinerary(all);
    final page = plan.open(sat);
    expect(plan.journeys.length, 9);
    final cells = [
      for (final s in page.stretches)
        for (var wall = s.from; wall < s.to; wall++) plan.cellAt(s.leg, wall),
    ];
    expect(cells.toSet().length, cells.length);
    // Ends an hour behind, so the date lasts an hour longer.
    expect(page.length, 50);
  });

  test('nothing after a journey opens until it is set up', () {
    final plan = Itinerary([trip(1, sat, 24, london, null, null)]);
    expect(plan.open(sat).waiting, null);
    expect(shape(plan.open(sat)), '26/00+24');
    expect(plan.open(sun).waiting?.id, '1' * 32);
    expect(plan.open(DateTime(2026, 12, 25)).waiting, null);
    expect(plan.previous(plan.open(sun)).day, sat);
    expect(plan.next(plan.open(sat)).waiting, isNotNull);
  });

  test('saved, reopened, painted, moved to another month and undone', () async {
    final root = MemoryDirectory();
    final file = DataFile(root, 'kronoblok.json');
    var journal = Journal(file: file);
    await journal.initialize();
    final eve = DateTime(2026, 12, 31);
    await journal.paint(eve, [40, 41], 'food');
    final plain = root.files[journal.monthPath('2026-12')]!;
    expect(plain, isNot(contains('journeys')));

    final flight = trip(1, eve, 42, tokyo, honolulu, 7.5);
    await journal.saveJourneys([flight]);
    final page = journal.state.itinerary.open(eve);
    final late = trip(2, eve, 46, honolulu, tokyo, 8);
    await journal.saveJourneys([late]);
    final both = journal.state.itinerary.open(eve);
    expect(both.journeys.length, 2);
    // One stroke over the first time round, on board, and next year.
    final cells = <Cell>[
      SlotCell(wallSlot(eve, 0)),
      JourneyCell(flight.id, 2, aboard: true),
      JourneyCell(flight.id, wallSlot(eve, 20), aboard: false),
      SlotCell(wallSlot(DateTime(2027, 1, 2), 47)),
    ];
    await journal.paintCells(cells, 'sleep');
    expect(root.files[journal.monthPath('2027-01')], contains('2027-01-02/47'));

    final other = Journal(file: file);
    await other.initialize();
    expect(
      [for (final c in cells) other.state.tagIn(c)],
      [for (final _ in cells) 'sleep'],
    );
    expect(other.state.itinerary.journeys.first.to, honolulu);
    other.dispose();

    await journal.undo();
    expect(
      [for (final c in cells) journal.state.tagIn(c)],
      [for (final _ in cells) null],
    );
    await journal.undo();
    expect(shape(journal.state.itinerary.open(eve)), shape(page));

    final moved = journal.state.journeys[flight.id]!.copyWith(
      start: wallSlot(DateTime(2027, 1, 1), 4),
    );
    await journal.saveJourneys([moved]);
    expect(
      jsonDecode(root.files[journal.monthPath('2026-12')]!)['journeys'],
      isEmpty,
    );
    await journal.undo();
    expect(journal.state.journeys[flight.id]!.start, flight.start);
    journal.dispose();

    journal = Journal(file: file);
    await journal.initialize();
    expect(journal.state.journeys.length, 1);
    await journal.saveJourneys(const [], removed: flight.id);
    expect(journal.state.journeys, isEmpty);
    expect(journal.state.slots.length, 2);
    journal.dispose();
  });

  test('totals leave out hours that never happened', () async {
    final journal = Journal(file: DataFile(MemoryDirectory(), 'k.json'));
    await journal.initialize();
    await journal.paint(sat, List.generate(48, (i) => i), 'work');
    await journal.saveJourneys([trip(1, sat, 38, london, tokyo, 14)]);
    await journal.paintCells([
      for (var i = 0; i < 6; i++) JourneyCell('1' * 32, i, aboard: true),
    ], 'sleep');
    expect(journal.state.totals(sat, 2), {
      'work': 38,
      'sleep': 6,
      transitTotal: 22,
    });
    expect(journal.state.capacity(sat, 2), 78);
    expect(journal.state.capacity(sun, 7), 336);
    journal.dispose();
  });

  test('an unknown kind of journey, and unknown details, are kept', () {
    final json = trip(1, sat, 38, london, tokyo, 14).toJson()
      ..addAll({'mode': 'airship', 'seat': '12A'});
    final journey = Journey.fromJson(json);
    expect(journey.mode, TravelMode.other);
    expect(journey.copyWith(minutes: () => 60).toJson()['mode'], 'airship');
    expect(journey.toJson()['seat'], '12A');
    expect(journey.copyWith(mode: TravelMode.boat).toJson()['mode'], 'boat');
  });
}
