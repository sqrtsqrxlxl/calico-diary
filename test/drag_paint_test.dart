import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/model.dart';

import 'app_test.dart' show launch, close;
import 'support/memory_directory.dart';

Finder cell(int slot) => find.byKey(ValueKey('slot-$slot'));

Color surface(WidgetTester tester, int slot) =>
    tester.widget<Material>(find.byKey(ValueKey('slot-surface-$slot'))).color!;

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
    testWidgets('$device: drag previews a full range and saves one undo step', (
      tester,
    ) async {
      final journal = await launch(tester);
      final directory = journal.file.directory as MemoryDirectory;
      final original = Map.of(directory.files);
      final day = calendarDay(DateTime.now());
      final empty = surface(tester, 0);
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(
        tester.getCenter(cell(0)),
        kind: device,
      );
      await gesture.moveTo(tester.getCenter(cell(7)));
      await tester.pump();
      expect(journal.state.slots, isEmpty);
      expect(directory.files, original);
      for (var slot = 0; slot <= 7; slot++) {
        expect(surface(tester, slot), isNot(empty));
      }
      expect(surface(tester, 8), empty);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(journal.state.totals(day, 1), {'food': 8});
      for (var slot = 0; slot <= 7; slot++) {
        expect(journal.state.tagAt(day, slot)?.id, 'food');
      }
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(journal.state.slots, isEmpty);
      expect(journal.canUndo, false);
      expect(tester.takeException(), isNull);
      await close(tester, journal);
    });
  }

  testWidgets('reverse drag and backtracking adjust the range before release', (
    tester,
  ) async {
    final journal = await launch(tester);
    final day = calendarDay(DateTime.now());
    final empty = surface(tester, 0);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(cell(9)));
    await gesture.moveTo(tester.getCenter(cell(1)));
    await tester.pump();
    expect(surface(tester, 1), isNot(empty));
    await gesture.moveTo(tester.getCenter(cell(5)));
    await tester.pump();
    expect(surface(tester, 1), empty);
    expect(surface(tester, 4), empty);
    expect(surface(tester, 5), isNot(empty));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(journal.state.totals(day, 1), {'food': 5});
    expect(journal.state.tagAt(day, 4), isNull);
    expect(journal.state.tagAt(day, 10), isNull);
    await close(tester, journal);
  });

  testWidgets('painting still works after taps and long-press selection', (
    tester,
  ) async {
    final journal = await launch(tester);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(cell(0));
    await tester.pumpAndSettle();
    await tester.drag(
      cell(1),
      tester.getCenter(cell(5)) - tester.getCenter(cell(1)),
    );
    await tester.pumpAndSettle();
    expect(journal.state.slots.length, 6);
    await tester.longPress(cell(6));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel selection'));
    await tester.pumpAndSettle();
    await tester.drag(
      cell(6),
      tester.getCenter(cell(9)) - tester.getCenter(cell(6)),
    );
    await tester.pumpAndSettle();
    expect(journal.state.slots.length, 10);
    await close(tester, journal);
  });

  testWidgets('a second finger cannot move or commit the active stroke', (
    tester,
  ) async {
    final journal = await launch(tester);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    final first = await tester.startGesture(
      tester.getCenter(cell(0)),
      pointer: 1,
    );
    await first.moveTo(tester.getCenter(cell(3)));
    await tester.pump();
    final second = await tester.startGesture(
      tester.getCenter(cell(8)),
      pointer: 2,
    );
    await second.moveTo(tester.getCenter(cell(10)));
    await second.up();
    await tester.pump();
    expect(journal.state.slots, isEmpty);
    await first.moveTo(tester.getCenter(cell(5)));
    await first.up();
    await tester.pumpAndSettle();
    expect(journal.state.slots.length, 6);
    await close(tester, journal);
  });

  testWidgets('eraser drags clear a range and one undo restores all of it', (
    tester,
  ) async {
    final journal = await launch(tester);
    final day = calendarDay(DateTime.now());
    final empty = surface(tester, 0);
    await journal.paint(day, List.generate(10, (i) => i), 'food');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Eraser'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(cell(2)));
    await gesture.moveTo(tester.getCenter(cell(7)));
    await tester.pump();
    expect(surface(tester, 3), empty);
    expect(journal.state.totals(day, 1), {'food': 10});
    await gesture.up();
    await tester.pumpAndSettle();
    expect(journal.state.totals(day, 1), {'food': 4});
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(journal.state.totals(day, 1), {'food': 10});
    await close(tester, journal);
  });

  testWidgets('cancelling a stroke discards the preview without a write', (
    tester,
  ) async {
    final journal = await launch(tester);
    final directory = journal.file.directory as MemoryDirectory;
    final original = Map.of(directory.files);
    final empty = surface(tester, 0);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(cell(0)));
    await gesture.moveTo(tester.getCenter(cell(7)));
    await tester.pump();
    expect(surface(tester, 0), isNot(empty));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(surface(tester, 0), empty);
    expect(journal.state.slots, isEmpty);
    expect(directory.files, original);
    await close(tester, journal);
  });

  testWidgets('horizontal cell drags paint without navigating to another day', (
    tester,
  ) async {
    final journal = await launch(tester, size: const Size(1280, 800));
    final day = calendarDay(DateTime.now());
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(tester.getCenter(cell(0)));
    await gesture.moveTo(tester.getCenter(cell(1)));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(journal.state.totals(day, 1), {'food': 2});
    expect(journal.state.slots.length, 2);
    await tester.tap(cell(2));
    await tester.pumpAndSettle();
    expect(journal.state.tagAt(day, 2)?.id, 'food');
    await close(tester, journal);
  });

  testWidgets('hand mode and hour gutter allow scrolling with a tag selected', (
    tester,
  ) async {
    final journal = await launch(tester);
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    final position = timelinePosition(tester);
    final start = tester.getCenter(find.text('8'));
    await tester.dragFrom(start, const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(journal.state.slots, isEmpty);
    position.jumpTo(0);
    await tester.pump();
    await tester.tap(find.byTooltip('Scroll timeline'));
    await tester.pumpAndSettle();
    await tester.drag(cell(12), const Offset(0, -160));
    await tester.pumpAndSettle();
    expect(position.pixels, greaterThan(0));
    expect(journal.state.slots, isEmpty);
    position.jumpTo(0);
    await tester.pump();
    // Picking even the same tag returns to painting.
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.drag(
      cell(0),
      tester.getCenter(cell(5)) - tester.getCenter(cell(0)),
    );
    await tester.pumpAndSettle();
    expect(journal.state.slots.length, 6);
    await close(tester, journal);
  });

  testWidgets('holding a stroke near the edge scrolls and extends the range', (
    tester,
  ) async {
    final journal = await launch(tester, size: const Size(360, 740));
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    final viewport = tester.getRect(find.byKey(const ValueKey('day-timeline')));
    final gesture = await tester.startGesture(tester.getCenter(cell(0)));
    await gesture.moveTo(
      Offset(tester.getCenter(cell(1)).dx, viewport.bottom - 4),
    );
    await tester.pump();
    final position = timelinePosition(tester);
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 32));
    }
    expect(position.pixels, position.maxScrollExtent);
    expect(journal.state.slots, isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(journal.state.slots.length, 48);
    final stopped = position.pixels;
    await tester.pump(const Duration(seconds: 1));
    expect(position.pixels, stopped);
    expect(tester.takeException(), isNull);
    await close(tester, journal);
  });

  testWidgets('save failure clears preview and retains the previous database', (
    tester,
  ) async {
    final journal = await launch(tester);
    final directory = journal.file.directory as MemoryDirectory;
    final original = Map.of(directory.files);
    final empty = surface(tester, 0);
    directory.writeBlocked = true;
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.drag(
      cell(0),
      tester.getCenter(cell(7)) - tester.getCenter(cell(0)),
    );
    await tester.pumpAndSettle();
    expect(journal.state.slots, isEmpty);
    expect(directory.files, original);
    expect(surface(tester, 0), empty);
    expect(find.textContaining('Cannot save'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester, journal);
  });
}
