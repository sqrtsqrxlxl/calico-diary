import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calico/app.dart';
import 'package:calico/apps/media_log/controller.dart';
import 'package:calico/apps/media_log/model.dart';
import 'package:calico/apps/media_log/view.dart';
import 'package:calico/apps/plain_tasks/controller.dart';
import 'package:calico/apps/plain_tasks/main.dart';
import 'package:calico/apps/plain_tasks/task_editor.dart';
import 'package:calico/day_view.dart';
import 'package:calico/portable.dart';
import 'package:calico/storage.dart';
import 'package:calico/suite.dart';
import 'package:calico/workspace.dart';

import 'dart:io';

import 'language_test.dart' show loadFonts;
import 'support/memory_directory.dart';

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  test('errors read as sentences, without Dart class names', () {
    expect(describeError(StateError('No folder')), 'No folder');
    expect(describeError(Exception('Went wrong')), 'Went wrong');
    expect(
      describeError(const FileSystemException('Your tasks file is missing.')),
      'Your tasks file is missing.',
    );
    expect(
      describeError(
        const FileSystemException(
          'Cannot open file',
          'x.json',
          OSError('Access is denied.', 5),
        ),
      ),
      'Cannot open file: Access is denied.',
    );
    expect(describeError(const DataChanged()), contains('changed outside'));
  });

  test('task dates are shown in words and unknown text is left alone', () {
    final now = DateTime(2026, 12, 8, 10);
    String at(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} 16:30:00';
    expect(taskDateLabel(at(now), now: now), 'Today, 16:30');
    expect(
      taskDateLabel(at(DateTime(2026, 12, 9)), now: now),
      'Tomorrow, 16:30',
    );
    expect(
      taskDateLabel(at(DateTime(2026, 11, 3)), now: now),
      'Tue 3 Nov, 16:30',
    );
    expect(
      taskDateLabel(at(DateTime(2027, 1, 4)), now: now),
      'Mon 4 Jan 2027, 16:30',
    );
    expect(taskDateLabel('next week', now: now), 'next week');
  });

  testWidgets('launcher describes each app without file paths', (tester) async {
    phone(tester);
    final root = MemoryDirectory();
    root.files['Todo/tasks.txt'] = '<Todo-List>\nMy Day\n===Tasks===\n';
    final workspace = AppWorkspace();
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    expect(find.text('Choose a data folder'), findsOneWidget);
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(key: UniqueKey(), workspace: workspace));
    await tester.pumpAndSettle();
    expect(find.text('Choose a data folder'), findsNothing);
    expect(find.text('Todo/tasks.txt'), findsNothing);
    expect(find.textContaining('kronoblok.json'), findsNothing);
    expect(find.text('To-do lists'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    workspace.dispose();
  });

  testWidgets('the arrows stay put and Today sits left of Select', (
    tester,
  ) async {
    await tester.runAsync(loadFonts);
    addTearDown(() => setLanguage(Language.english));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final language in Language.values) {
      setLanguage(language);
      for (final (width, scale) in [
        (320.0, 1.0),
        (411.0, 1.0),
        (360.0, 2.0),
        (1280.0, 1.0),
      ]) {
        tester.view.physicalSize = Size(width, 844);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        final journal = Journal(
          file: DataFile(MemoryDirectory(), 'kronoblok.json'),
        );
        await journal.initialize();
        await tester.pumpWidget(
          KronoblokApp(key: UniqueKey(), journal: journal),
        );
        await tester.pumpAndSettle();
        final next = find.byTooltip(tr.kronoNextDay);
        final previous = find.byTooltip(tr.kronoPreviousDay);
        final today = find.text(tr.commonToday);
        final places = (tester.getRect(previous), tester.getRect(next));
        expect(today, findsNothing);
        // Tapping the same spot again and again keeps moving forward.
        final spot = tester.getCenter(next);
        for (var i = 0; i < 9; i++) {
          await tester.tapAt(spot);
          await tester.pumpAndSettle();
          expect((tester.getRect(previous), tester.getRect(next)), places);
          expect(today, findsOneWidget);
        }
        final select = tester.getRect(find.text(tr.commonSelect));
        final button = tester.getRect(today);
        expect(button.right, lessThan(select.left));
        expect(button.center.dy, closeTo(select.center.dy, 1));
        expect(button.top, greaterThan(places.$2.bottom));
        await tester.tap(today);
        await tester.pumpAndSettle();
        expect(today, findsNothing);
        // The same in the week view.
        await tester.tap(find.text(tr.kronoWeek));
        await tester.pumpAndSettle();
        final weekSpot = tester.getCenter(find.byTooltip(tr.kronoNextWeek));
        for (var i = 0; i < 9; i++) {
          await tester.tapAt(weekSpot);
          await tester.pumpAndSettle();
          expect(
            tester.getRect(find.byTooltip(tr.kronoNextWeek)).contains(weekSpot),
            isTrue,
          );
        }
        expect(today, findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        journal.dispose();
      }
    }
  });

  testWidgets('hours and filters stay whole at the largest text size', (
    tester,
  ) async {
    phone(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final journal = Journal(
      file: DataFile(MemoryDirectory(), 'kronoblok.json'),
    );
    await journal.initialize();
    await tester.pumpWidget(KronoblokApp(journal: journal));
    await tester.pumpAndSettle();
    final hour = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byKey(const ValueKey('hour-row-23')),
        matching: find.text('23', findRichText: true),
      ),
    );
    // On one line, not broken into "2" and "3".
    expect(hour.size.width, greaterThan(hour.size.height / 2));
    await tester.pumpWidget(const SizedBox());
    journal.dispose();

    final root = MemoryDirectory();
    root.files['tasks.txt'] = '<Todo-List>\n\nA\n\n[] x\n\n---\n\nB\n\n[] y\n';
    final workspace = AppWorkspace();
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plain Tasks'));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('list-filter'));
    final label = find.descendant(of: row, matching: find.text('All lists'));
    expect(
      tester.getSize(row).height,
      greaterThan(tester.getSize(label).height + 8),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
    workspace.dispose();
  });

  testWidgets('a phone on its side keeps rows that can be read and tapped', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(914, 411);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final journal = Journal(
      file: DataFile(MemoryDirectory(), 'kronoblok.json'),
    );
    await journal.initialize();
    await tester.pumpWidget(KronoblokApp(journal: journal));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byKey(const ValueKey('hour-row-9'))).height,
      greaterThanOrEqualTo(40),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    journal.dispose();
  });

  testWidgets(
    'day view opens on the current hour and shows the brush in hand',
    (tester) async {
      phone(tester);
      scrollTimelineToNow = true;
      addTearDown(() => scrollTimelineToNow = false);
      final journal = Journal(
        file: DataFile(MemoryDirectory(), 'kronoblok.json'),
      );
      await journal.initialize();
      await tester.pumpWidget(KronoblokApp(journal: journal));
      await tester.pumpAndSettle();
      final position = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byKey(const ValueKey('day-timeline')),
              matching: find.byType(Scrollable),
            ),
          )
          .position;
      final hour = DateTime.now().hour;
      if (hour > 2) expect(position.pixels, greaterThan(0));
      expect(
        tester.getRect(find.byKey(ValueKey('hour-row-$hour'))).top,
        lessThan(844),
      );
      // Monday-first calendar, matching the week view.
      await tester.tap(find.byKey(const ValueKey('day-date-toggle')));
      await tester.pumpAndSettle();
      final headers = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(CalendarDatePicker),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Text &&
                    const {'M', 'T', 'W', 'F', 'S'}.contains(w.data),
              ),
            ),
          )
          .map((text) => text.data)
          .toList();
      expect(headers.take(7), ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
      await tester.tap(find.byKey(const ValueKey('day-date-toggle')));
      await tester.pumpAndSettle();
      // Tapping the brush in hand puts it down again.
      expect(find.byIcon(Icons.brush), findsNothing);
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.brush), findsOneWidget);
      await tester.tap(find.text('Food').last);
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.brush), findsNothing);
      // "Today" is offered only away from today.
      expect(find.text('Today'), findsNothing);
      await tester.tap(find.byTooltip('Next day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('Today'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      journal.dispose();
    },
  );

  testWidgets('tapping a task row opens it, and dates read in words', (
    tester,
  ) async {
    phone(tester);
    final model = TodoController()
      ..loadPreview(
        'My list\n===Tasks===\n[] Buy tea; due 2020-03-02 09:15:00;\n',
      );
    await tester.pumpWidget(PlainTasksApp(controller: model));
    await tester.pumpAndSettle();
    expect(find.text('Overdue · Mon 2 Mar 2020, 09:15'), findsOneWidget);
    await tester.tap(find.text('Buy tea'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditor), findsOneWidget);
    expect(find.text('Mon 2 Mar 2020, 09:15'), findsOneWidget);
    // Enter saves, and the stored date is untouched by the readable form.
    await tester.enterText(
      find.byKey(const ValueKey('task-title')),
      'Buy green tea',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(TaskEditor), findsNothing);
    expect(
      model.document.source,
      contains('[] Buy green tea; due 2020-03-02 09:15:00;'),
    );
    // Search can be cleared in one tap.
    await tester.enterText(find.byType(TextField).first, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching tasks.'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(find.text('Buy green tea'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MochaList hides empty groups and offers undo after a delete', (
    tester,
  ) async {
    phone(tester);
    final model = MediaController(
      DataFile(MemoryDirectory(), 'mochalist.json'),
    );
    await model.initialize();
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: MediaLogHome(
          controller: model,
          onApps: () {},
          onDataFolder: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No titles yet'), findsOneWidget);
    expect(find.text('Dropped'), findsNothing);
    await model.saveEntry(
      MediaEntry(
        id: 'one',
        title: 'The Trial',
        description: '',
        tagId: model.document.tags.first.id,
        status: MediaStatus.planned,
        rating: null,
        createdAt: '2026-11-05T12:00:00Z',
        updatedAt: '2026-11-05T12:00:00Z',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(MediaStatus.planned.label), findsOneWidget);
    expect(find.text('Dropped'), findsNothing);
    await tester.tap(find.byTooltip('Entry actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(model.document.entries, isEmpty);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(model.document.entries.single.title, 'The Trial');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    model.dispose();
  });
}
