import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/model.dart';

import 'app_test.dart' show launch, close;
import 'support/memory_directory.dart';

Finder cell(int slot) => find.byKey(ValueKey('slot-$slot'));

String visibleDate(WidgetTester tester) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byKey(const ValueKey('day-date-toggle')),
            matching: find.byType(Text),
          )
          .first,
    )
    .data!;

ScrollPosition timelinePosition(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(
        of: find.byKey(const ValueKey('day-timeline')),
        matching: find.byType(Scrollable),
      ),
    )
    .position;

void main() {
  for (final device in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    for (final size in [const Size(360, 800), const Size(1280, 800)]) {
      testWidgets(
        '$device at $size: drags never paint, erase, or change dates',
        (tester) async {
          final journal = await launch(tester, size: size);
          final day = calendarDay(DateTime.now());
          await journal.paint(day, List.generate(8, (i) => i), 'food');
          await tester.pumpAndSettle();
          final directory = journal.file.directory as MemoryDirectory;
          final original = Map.of(directory.files);
          final date = visibleDate(tester);
          for (final brush in ['Work', 'Eraser']) {
            await tester.tap(find.text(brush).last);
            await tester.pumpAndSettle();
            final position = timelinePosition(tester);
            for (final endpoint in [1, 7]) {
              position.jumpTo(0);
              await tester.pump();
              final gesture = await tester.startGesture(
                tester.getCenter(cell(0)),
                kind: device,
              );
              await gesture.moveTo(tester.getCenter(cell(endpoint)));
              await tester.pump(const Duration(milliseconds: 100));
              expect(directory.files, original);
              await gesture.up();
              await tester.pumpAndSettle();
              expect(directory.files, original);
              expect(visibleDate(tester), date);
            }
            for (final delta in [const Offset(-120, 0), const Offset(120, 0)]) {
              final gesture = await tester.startGesture(
                tester.getCenter(find.byKey(const ValueKey('day-date-bar'))),
                kind: device,
              );
              await gesture.moveBy(delta);
              await gesture.up();
              await tester.pumpAndSettle();
              expect(visibleDate(tester), date);
              expect(find.byType(CalendarDatePicker), findsNothing);
              expect(directory.files, original);
            }
          }
          expect(find.byTooltip('Scroll timeline'), findsNothing);
          expect(find.byTooltip('Paint blocks'), findsNothing);
          expect(tester.takeException(), isNull);
          await close(tester, journal);
        },
      );
    }
  }

  testWidgets(
    'phone: scroll over blocks with a tag or eraser selected, then tap to edit',
    (tester) async {
      final journal = await launch(tester);
      final day = calendarDay(DateTime.now());
      final directory = journal.file.directory as MemoryDirectory;
      final date = visibleDate(tester);
      for (final brush in ['Food', 'Eraser']) {
        await tester.tap(find.text(brush).last);
        await tester.pumpAndSettle();
        final original = Map.of(directory.files);
        final position = timelinePosition(tester);
        position.jumpTo(0);
        await tester.pump();
        await tester.drag(cell(12), const Offset(0, -180));
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(0));
        expect(directory.files, original);
        expect(visibleDate(tester), date);
        position.jumpTo(0);
        await tester.pump();
        await tester.tap(cell(0));
        await tester.pumpAndSettle();
        expect(
          journal.state.tagAt(day, 0)?.id,
          brush == 'Food' ? 'food' : null,
        );
      }
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(journal.state.tagAt(day, 0)?.id, 'food');
      expect(tester.takeException(), isNull);
      await close(tester, journal);
    },
  );
}
