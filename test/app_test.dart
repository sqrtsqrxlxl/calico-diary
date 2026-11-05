import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/app.dart';
import 'package:kronoblok/model.dart';
import 'package:kronoblok/storage.dart';

import 'support/memory_directory.dart';

Future<Journal> launch(
  WidgetTester tester, {
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final journal = Journal(file: DataFile(MemoryDirectory(), 'kronoblok.json'));
  await journal.initialize();
  await tester.pumpWidget(KronoblokApp(journal: journal));
  await tester.pumpAndSettle();
  return journal;
}

Future<void> close(WidgetTester tester, Journal journal) async {
  await tester.pumpWidget(const SizedBox());
  journal.dispose();
}

void main() {
  testWidgets(
    'visual color picker keeps hex, dragging, hue, presets and saved tags in sync',
    (tester) async {
      final journal = await launch(tester, size: const Size(360, 800));
      await tester.tap(find.text('Tags'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      final hex = find.byType(TextField).last;
      await tester.enterText(hex, 'FF0000');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('hsl-plane')));
      await tester.pumpAndSettle();
      await tester.tapAt(
        tester.getCenter(find.byKey(const ValueKey('hsl-plane'))),
      );
      await tester.pumpAndSettle();
      String hexValue() => tester.widget<TextField>(hex).controller!.text;
      expect(hexValue(), 'BF4040');
      await tester.ensureVisible(find.byKey(const ValueKey('hsl-hue')));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byKey(const ValueKey('hsl-hue')),
        const Offset(80, 0),
      );
      await tester.pumpAndSettle();
      expect(hexValue(), isNot('BF4040'));
      expect(hexValue(), matches(RegExp(r'^[0-9A-F]{6}$')));
      await tester.ensureVisible(find.text('Presets'));
      await tester.tap(find.text('Presets'));
      await tester.pumpAndSettle();
      final swatch = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics && widget.properties.label == 'Color 343a40',
      );
      await tester.ensureVisible(swatch);
      await tester.pumpAndSettle();
      await tester.tap(swatch);
      await tester.pumpAndSettle();
      expect(hexValue(), '343A40');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(journal.state.tags['food']!.color, 0xff343a40);
      expect(tester.takeException(), isNull);
      await close(tester, journal);
    },
  );

  testWidgets(
    'day: chronological pairs, hour gutter, vertical palette, and dim night colors',
    (tester) async {
      final journal = await launch(tester);
      final today = calendarDay(DateTime.now());
      for (final size in [const Size(360, 800), const Size(1280, 800)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        final first = tester.getRect(find.byKey(const ValueKey('slot-0')));
        final second = tester.getRect(find.byKey(const ValueKey('slot-1')));
        final third = tester.getRect(find.byKey(const ValueKey('slot-2')));
        final fourth = tester.getRect(find.byKey(const ValueKey('slot-3')));
        expect(first.top, second.top);
        expect(first.left, third.left);
        expect(second.left, fourth.left);
        expect(second.left, greaterThan(first.right));
        expect(third.top, greaterThan(first.bottom));
        expect(tester.getRect(find.text('0')).right, lessThan(first.left));
        expect(
          tester.getRect(find.text('Food')).left,
          greaterThan(second.right),
        );
        expect(
          tester.getRect(find.text('Life')).top,
          greaterThan(tester.getRect(find.text('Food')).bottom),
        );
        expect(find.byKey(const ValueKey('hour-row-23')), findsOneWidget);
        expect(find.text('00:00'), findsNothing);
        expect(find.text('NIGHT'), findsNothing);
        expect(tester.takeException(), isNull);
      }
      Color surface(int slot) => tester
          .widget<Material>(find.byKey(ValueKey('slot-surface-$slot')))
          .color!;
      expect(
        surface(0).computeLuminance(),
        lessThan(surface(12).computeLuminance()),
      );
      expect(
        surface(36).computeLuminance(),
        lessThan(surface(35).computeLuminance()),
      );
      await journal.paint(today, [0, 12], 'food');
      await tester.pumpAndSettle();
      expect(
        surface(0).computeLuminance(),
        lessThan(surface(12).computeLuminance()),
      );
      await close(tester, journal);
    },
  );

  testWidgets(
    'day: inline calendar collapses after selection; swipes change dates without painting',
    (tester) async {
      final journal = await launch(tester, size: const Size(360, 740));
      final now = calendarDay(DateTime.now());
      final target = DateTime(now.year, now.month, now.day == 1 ? 2 : 1);
      await tester.tap(find.byKey(const ValueKey('day-date-toggle')));
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsOneWidget);
      await tester.tap(
        find
            .descendant(
              of: find.byType(CalendarDatePicker),
              matching: find.text('${target.day}'),
            )
            .last,
      );
      await tester.pumpAndSettle();
      expect(find.byType(CalendarDatePicker), findsNothing);
      await tester.tap(find.text('Food'));
      await tester.tap(find.byKey(const ValueKey('slot-0')));
      await tester.pumpAndSettle();
      expect(journal.state.slots[slotKey(target, 0)], 'food');
      await tester.fling(
        find.byKey(const ValueKey('day-date-swipe')),
        const Offset(-150, 0),
        800,
      );
      await tester.pumpAndSettle();
      expect(journal.state.slots.length, 1);
      await tester.tap(find.byKey(const ValueKey('slot-1')));
      await tester.pumpAndSettle();
      expect(journal.state.slots[slotKey(shiftDay(target, 1), 1)], 'food');
      await tester.fling(
        find.byKey(const ValueKey('day-date-swipe')),
        const Offset(150, 0),
        800,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('slot-2')));
      await tester.pumpAndSettle();
      expect(journal.state.slots[slotKey(target, 2)], 'food');
      expect(tester.takeException(), isNull);
      await close(tester, journal);
    },
  );

  testWidgets(
    'phone: paint, multi-select a range, erase, undo, and navigate days',
    (tester) async {
      final journal = await launch(tester);
      await tester.tap(find.text('Food').last);
      await tester.tap(find.byKey(const ValueKey('slot-0')));
      await tester.pumpAndSettle();
      final today = calendarDay(DateTime.now());
      expect(journal.state.tagAt(today, 0)?.id, 'food');
      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('slot-1')));
      await tester.tap(find.byKey(const ValueKey('slot-3')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Range'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      expect(journal.state.totals(today, 1), {'food': 4});
      await tester.tap(find.byTooltip('Eraser'));
      await tester.tap(find.byKey(const ValueKey('slot-0')));
      await tester.pumpAndSettle();
      expect(journal.state.totals(today, 1), {'food': 3});
      await tester.tap(find.byTooltip('Undo'));
      await tester.pumpAndSettle();
      expect(journal.state.totals(today, 1), {'food': 4});
      await tester.tap(find.byTooltip('Previous day'));
      await tester.pumpAndSettle();
      expect(find.text('0h'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await close(tester, journal);
    },
  );

  testWidgets('phone: custom tag, hex color, archive and restore', (
    tester,
  ) async {
    final journal = await launch(tester, size: const Size(360, 800));
    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('New tag').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Piano');
    await tester.enterText(find.byType(TextField).last, '123456');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      journal.state.activeTags.where((tag) => tag.name == 'Piano').single.color,
      0xff123456,
    );
    await tester.ensureVisible(find.text('Piano'));
    await tester.tap(find.text('Piano'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    expect(journal.state.activeTags.any((tag) => tag.name == 'Piano'), false);
    await tester.ensureVisible(find.text('Archived (1)'));
    await tester.tap(find.text('Archived (1)'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('Restore tag'));
    await tester.tap(find.byTooltip('Restore tag'));
    await tester.pumpAndSettle();
    expect(journal.state.activeTags.any((tag) => tag.name == 'Piano'), true);
    expect(tester.takeException(), isNull);
    await close(tester, journal);
  });

  testWidgets(
    'desktop and narrow phone: week and tag layouts render without overflow',
    (tester) async {
      final journal = await launch(tester, size: const Size(1280, 800));
      for (final size in [const Size(1280, 800), const Size(360, 740)]) {
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        await tester.tap(find.text('Week'));
        await tester.pumpAndSettle();
        expect(find.text(' / 168h'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Tags'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Focus'));
        await tester.tap(find.text('Focus'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        expect(journal.state.tags.containsKey('deep-work'), true);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Day'));
        await tester.pumpAndSettle();
      }
      await close(tester, journal);
    },
  );
}
