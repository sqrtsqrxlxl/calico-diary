import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/document.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';

const source =
    'Home\n'
    '===Inbox===\n'
    '[] Buy tea\n'
    '  > Green, loose leaf\n'
    '[] Call Sam\n'
    '-> [] Book table\n'
    '[] Water plants\n'
    '\n'
    '===Errands===\n'
    '[] Post letter\n'
    '\n'
    '---\n'
    '\n'
    'Work\n'
    '===Today===\n'
    '[] Send report\n';

TodoTask task(TodoDocument doc, String title) =>
    doc.tasks.firstWhere((t) => t.title == title);

void main() {
  group('batch edits in the file', () {
    test('move keeps descriptions and order, and drops a broken link', () {
      final doc = TodoDocument.parse(source);
      final errands = doc.groups.firstWhere(
        (g) => g.headings.contains('Errands'),
      );
      final next = TodoDocument.parse(
        doc.moveTasks([task(doc, 'Book table'), task(doc, 'Buy tea')], errands),
      );
      expect(
        next.tasks
            .where((t) => t.group.headings.contains('Errands'))
            .map((t) => t.title),
        ['Post letter', 'Buy tea', 'Book table'],
      );
      expect(task(next, 'Buy tea').description, 'Green, loose leaf');
      expect(task(next, 'Book table').deferred, isFalse);
      expect(
        next.tasks
            .where((t) => t.group.headings.contains('Inbox'))
            .map((t) => t.title),
        ['Call Sam', 'Water plants'],
      );
      expect(next.warnings, isEmpty);
    });

    test('a subtask goes with its parent and stays its child', () {
      final doc = TodoDocument.parse(source);
      final work = doc.groups.firstWhere((g) => g.list == 'Work');
      final next = TodoDocument.parse(
        doc.moveTasks([task(doc, 'Call Sam')], work),
      );
      expect(task(next, 'Book table').group.list, 'Work');
      expect(task(next, 'Book table').parent?.title, 'Call Sam');
    });

    test('complete ticks only open tasks, delete removes descriptions', () {
      final doc = TodoDocument.parse(source);
      final done = TodoDocument.parse(
        doc.completeTasks([task(doc, 'Buy tea'), task(doc, 'Book table')]),
      );
      expect(task(done, 'Buy tea').done, isTrue);
      expect(task(done, 'Book table').done, isFalse);
      final deleted = doc.deleteTasks([
        task(doc, 'Buy tea'),
        task(doc, 'Post letter'),
      ]);
      expect(deleted, isNot(contains('Buy tea')));
      expect(deleted, isNot(contains('Green, loose leaf')));
      expect(deleted, isNot(contains('Post letter')));
      expect(deleted, contains('[] Call Sam'));
    });
  });

  Future<TodoController> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final model = TodoController()..loadPreview(source);
    await tester.pumpWidget(PlainTasksApp(controller: model));
    await tester.pumpAndSettle();
    return model;
  }

  testWidgets('long press picks tasks and moves them to a section', (
    tester,
  ) async {
    final model = await open(tester);
    await tester.longPress(find.text('Buy tea'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Water plants'));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    expect(find.byTooltip('New task'), findsNothing);
    await tester.tap(find.byTooltip('Move to folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Errands').last);
    await tester.pumpAndSettle();
    final doc = model.document;
    expect(
      doc.tasks
          .where((t) => t.group.headings.contains('Errands'))
          .map((t) => t.title),
      ['Post letter', 'Buy tea', 'Water plants'],
    );
    expect(find.text('2 selected'), findsNothing);
    expect(find.text('Moved 2 tasks to Errands'), findsOneWidget);
  });

  testWidgets('a new folder can be made while moving', (tester) async {
    final model = await open(tester);
    await tester.longPress(find.text('Call Sam'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move to folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('move-new-folder')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-folder-name')),
      'Calls',
    );
    await tester.tap(find.text('Work').last);
    await tester.tap(find.byKey(const ValueKey('new-folder-create')));
    await tester.pumpAndSettle();
    final moved = task(model.document, 'Call Sam');
    expect(moved.group.list, 'Work');
    expect(moved.group.headings, ['Calls']);
    expect(model.document.source, contains('===Calls==='));
    // One change, so one Undo puts everything back.
    await model.undo();
    expect(model.document.source, source);
  });

  testWidgets('the list chips show one list at a time', (tester) async {
    await open(tester);
    expect(find.text('Post letter'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('list-filter')),
        matching: find.text('Work'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Send report'), findsOneWidget);
    expect(find.text('Post letter'), findsNothing);
    await tester.tap(find.text('All lists'));
    await tester.pumpAndSettle();
    expect(find.text('Post letter'), findsOneWidget);
  });

  testWidgets('a swiped-off task leaves To do and does not come back', (
    tester,
  ) async {
    final model = await open(tester);
    await tester.drag(find.text('Water plants'), const Offset(300, 0));
    await tester.pumpAndSettle();
    expect(task(model.document, 'Water plants').done, isTrue);
    expect(find.text('Water plants'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
