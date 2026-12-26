import 'dart:io';
import 'dart:ui' as ui;

import 'package:calico/app.dart';
import 'package:calico/day_view.dart';
import 'package:calico/journey.dart';
import 'package:calico/model.dart';
import 'package:calico/storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'journey_test.dart'
    show trip, london, tokyo, la, honolulu, badajoz, elvas;
import 'language_test.dart' show loadFonts;
import 'support/memory_directory.dart';

/// Set to a folder to look at the screens.
final shots = Platform.environment['TRAVEL_SHOTS'];

final sat = DateTime(2026, 12, 26);

void main() {
  setUp(() => scrollTimelineToNow = false);
  tearDown(() => scrollTimelineToNow = true);

  late Journal journal;
  final frame = GlobalKey();

  Future<void> open(
    WidgetTester tester, {
    List<Journey> trips = const [],
    Size size = const Size(390, 844),
  }) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    journal = Journal(file: DataFile(MemoryDirectory(), 'kronoblok.json'));
    await journal.initialize();
    await journal.paint(sat, List.generate(14, (i) => i), 'sleep');
    await journal.paint(sat, [20, 21, 22], 'work');
    for (final t in trips) {
      await journal.saveJourneys([t]);
    }
    await tester.pumpWidget(
      RepaintBoundary(
        key: frame,
        child: MaterialApp(
          theme: appTheme,
          debugShowCheckedModeBanner: false,
          locale: language.locale,
          supportedLocales: toolboxLocales,
          localizationsDelegates: toolboxLocalizations,
          home: JournalHome(journal: journal, now: () => sat),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    journal.dispose();
  }

  Future<void> look(WidgetTester tester, String name) async {
    expect(tester.takeException(), isNull, reason: name);
    if (shots == null) return;
    await tester.runAsync(() async {
      final image =
          await (frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$shots/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Finder key(String value) => find.byKey(ValueKey(value));
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the arrows stay put through journeys', (tester) async {
    addTearDown(() => setLanguage(Language.english));
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final trips = [
      trip(1, DateTime(2026, 12, 27), 44, london, tokyo, 14),
      trip(2, DateTime(2026, 12, 29), 42, tokyo, honolulu, 7.5),
      trip(3, DateTime(2026, 12, 31), 24, honolulu, badajoz, 20),
      trip(4, DateTime(2027, 1, 2), 24, badajoz, elvas, .5),
    ];
    for (final language in Language.values) {
      setLanguage(language);
      for (final (width, scale) in [
        (320.0, 1.0),
        (411.0, 1.0),
        (360.0, 2.0),
        (1280.0, 1.0),
      ]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        await open(tester, trips: trips, size: Size(width, 844));
        for (final arrow in [tr.kronoNextDay, tr.kronoPreviousDay]) {
          final place = tester.getRect(find.byTooltip(arrow));
          for (var i = 0; i < 10; i++) {
            await tester.tapAt(place.center);
            await tester.pumpAndSettle();
            expect(
              tester.getRect(find.byTooltip(arrow)),
              place,
              reason: '$language $width $scale tap $i',
            );
          }
          await look(tester, 'arrows-${language.name}-${width.round()}-$scale');
        }
        await close(tester);
      }
    }
  });

  testWidgets('a flight is added, set up, filled in, undone and removed', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('transit-brush'));
    expect(find.text(tr.travelTapWhenYouLeave), findsOneWidget);
    await look(tester, '01-pick');
    await tap(tester, key('slot-24'));
    expect(find.text(tr.travelWhereTo), findsOneWidget);
    await look(tester, '02-panel');
    await tap(tester, key('travel-to'));
    await tester.enterText(key('travel-search'), 'los');
    await tester.pumpAndSettle();
    await look(tester, '03-city');
    await tap(tester, find.text('Los Angeles'));
    final more = find.descendant(
      of: key('travel-time'),
      matching: find.byTooltip(tr.travelMore),
    );
    for (var i = 0; i < 22; i++) {
      await tester.tap(more);
    }
    await tester.pumpAndSettle();
    await look(tester, '04-set');
    await tap(tester, find.text(tr.travelDone));
    final journey = journal.state.journeys.values.single;
    expect((journey.blocks, journey.to!.name), (22, 'Los Angeles'));
    await look(tester, '05-joined');

    await tap(tester, key('journey-${journey.id}'));
    await tap(tester, find.text('Sleep').last);
    await tap(tester, key('slot-aboard-3'));
    expect(journal.state.journeys.values.single.aboard, {3: 'sleep'});
    await look(tester, '06-open');

    await journal.undo();
    await journal.undo();
    await tester.pumpAndSettle();
    expect(journal.state.journeys, isEmpty, reason: 'one step for the whole');
    await close(tester);
  });

  testWidgets('later days are locked until it is set up', (tester) async {
    await open(tester, trips: [trip(1, sat, 24, london, null, null)]);
    await look(tester, '07-unset');
    await tap(tester, find.byTooltip(tr.kronoNextDay));
    await look(tester, '08-locked');
    await tap(tester, find.text('Work').last);
    final before = journal.state.slots.length;
    await tester.tap(key('slot-4'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(journal.state.slots.length, before);
    await tap(tester, key('journey-set-up'));
    expect(find.text(tr.travelWhereTo), findsOneWidget);
    await tap(
      tester,
      find.descendant(
        of: key('travel-time'),
        matching: find.byTooltip(tr.travelMore),
      ),
    );
    // Putting the panel away keeps it.
    await tester.tapAt(const Offset(195, 20));
    await tester.pumpAndSettle();
    expect(journal.state.journeys.values.single.blocks, 1);
    await tap(tester, find.byTooltip(tr.kronoNextDay));
    await tap(tester, key('slot-4'));
    expect(journal.state.slots.length, before + 1);
    await close(tester);
  });

  testWidgets('both times round can be filled in apart', (tester) async {
    await open(tester, trips: [trip(1, sat, 42, tokyo, honolulu, 7.5)]);
    await tap(tester, find.text('Food').last);
    await tap(tester, key('slot-20'));
    final wall = wallSlot(sat, 20);
    await tap(tester, key('slot-1-$wall'));
    expect(journal.state.slots[slotKey(sat, 20)], 'food');
    expect(journal.state.journeys.values.single.again, {wall: 'food'});
    await look(tester, '09-before');
    await tap(tester, find.text(tr.kronoEraser));
    await tap(tester, key('slot-1-$wall'));
    expect(journal.state.slots[slotKey(sat, 20)], 'food');
    expect(journal.state.journeys.values.single.again, isEmpty);
    await tap(tester, key('arrive-${'1' * 32}'));
    expect(journal.state.journeys, isEmpty);
    await close(tester);
  });

  testWidgets('a journey between two others keeps them joined', (tester) async {
    await open(
      tester,
      trips: [
        trip(1, sat, 24, badajoz, elvas, .5),
        trip(2, sat, 26, elvas, badajoz, .5),
      ],
    );
    await tester.ensureVisible(key('leave-${'2' * 32}'));
    await look(tester, '10-border');
    // Going somewhere else first moves where the second one leaves from.
    await tap(tester, key('leave-${'1' * 32}'));
    await tap(tester, key('travel-to'));
    await tester.enterText(key('travel-search'), 'lisbon');
    await tester.pumpAndSettle();
    await tap(tester, find.text('Lisbon'));
    await tap(tester, find.text(tr.travelDone));
    expect(journal.state.journeys['2' * 32]!.from.name, 'Lisbon');
    // One that would run into the next is not saved.
    await tap(tester, key('leave-${'1' * 32}'));
    final more = find.descendant(
      of: key('travel-time'),
      matching: find.byTooltip(tr.travelMore),
    );
    for (var i = 0; i < 8; i++) {
      await tester.tap(more);
    }
    await tester.pumpAndSettle();
    expect(find.text(tr.travelClash), findsOneWidget);
    await look(tester, '11-clash');
    await tester.tapAt(const Offset(195, 5));
    await tester.pumpAndSettle();
    expect(journal.state.journeys['1' * 32]!.blocks, 1);
    await close(tester);
  });

  testWidgets('landing the next day, the day after, and the week', (
    tester,
  ) async {
    await open(tester, trips: [trip(1, sat, 38, london, tokyo, 14)]);
    await tester.ensureVisible(key('arrive-${'1' * 32}'));
    await look(tester, '12-next-day');
    await tap(tester, find.byTooltip(tr.kronoNextDay));
    expect(find.text('Mon 28 Dec 2026'), findsOneWidget);
    await look(tester, '13-after');
    await tap(tester, find.byTooltip(tr.kronoPreviousDay));
    await tap(tester, find.text(tr.kronoWeek));
    await look(tester, '14-week');
    await close(tester);
  });

  for (final language in Language.values) {
    for (final (device, size, scale) in const [
      ('phone', Size(360, 740), 1.0),
      ('large-text', Size(360, 740), 2.0),
      ('tiny', Size(300, 420), 1.0),
      ('side', Size(740, 360), 1.0),
      ('desktop', Size(1280, 800), 1.0),
    ]) {
      testWidgets('travel fits in ${language.id} on $device', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        setLanguage(language);
        addTearDown(() => setLanguage(Language.english));
        await open(
          tester,
          size: size,
          trips: [
            trip(1, sat, 14, london, la, 11),
            trip(2, sat, 30, la, tokyo, 12),
          ],
        );
        final id = '${language.id}-$device';
        await tap(tester, key('journey-${'1' * 32}'));
        await look(tester, '20-$id-day');
        await tap(tester, key('leave-${'1' * 32}'));
        await look(tester, '21-$id-panel');
        await tap(tester, key('travel-to'));
        await look(tester, '22-$id-city');
        await close(tester);
      });
    }
  }
}
