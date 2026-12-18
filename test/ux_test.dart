import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/app.dart';
import 'package:kronoblok/apps/media_log/controller.dart';
import 'package:kronoblok/apps/media_log/model.dart';
import 'package:kronoblok/apps/media_log/view.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';
import 'package:kronoblok/apps/plain_tasks/task_editor.dart';
import 'package:kronoblok/day_view.dart';
import 'package:kronoblok/portable.dart';
import 'package:kronoblok/storage.dart';
import 'package:kronoblok/suite.dart';
import 'package:kronoblok/workspace.dart';

import 'dart:io';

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
    expect(find.text('Choose where your data lives'), findsOneWidget);
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(key: UniqueKey(), workspace: workspace));
    await tester.pumpAndSettle();
    expect(find.text('Choose where your data lives'), findsNothing);
    expect(find.text('Todo/tasks.txt'), findsNothing);
    expect(find.textContaining('kronoblok.json'), findsNothing);
    expect(
      find.text('A to-do list kept in one plain text file'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    workspace.dispose();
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
    expect(find.text('Your list is empty'), findsOneWidget);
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
