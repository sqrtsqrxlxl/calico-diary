import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calico/apps/plain_tasks/controller.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/apps/plain_tasks/main.dart';
import 'package:calico/apps/plain_tasks/section_tree.dart';

const source =
    'Home\n'
    '===Inbox===\n'
    '[] Buy tea\n'
    '==Someday==\n'
    '[] Learn sitar\n'
    '\n'
    '===Errands===\n'
    '[] Post letter\n'
    '\n'
    '---\n'
    '\n'
    'Work\n'
    '[] Send report\n'
    '{Home/1|"Buy tea"} -> [] Ask\n';

TaskGroup folder(TodoDocument doc, String name) =>
    doc.groups.firstWhere((g) => g.headings.lastOrNull == name);

void main() {
  group('folders in the file', () {
    test('renaming a list keeps links into it working', () {
      final doc = TodoDocument.parse(source);
      final home = doc.groups.firstWhere((g) => g.list == 'Home');
      final next = TodoDocument.parse(doc.renameCategory(home, 'House'));
      expect(next.listNames, ['House', 'Work']);
      expect(next.source, contains('{House/1|"Buy tea"} -> [] Ask'));
      expect(next.warnings, isEmpty);
    });

    test('renaming a folder keeps its level', () {
      final doc = TodoDocument.parse(source);
      final next = doc.renameCategory(folder(doc, 'Someday'), 'Later');
      expect(next, contains('==Later==\n'));
      expect(folder(TodoDocument.parse(next), 'Later').headings, [
        'Inbox',
        'Later',
      ]);
    });

    test('deleting a folder can keep its tasks in the folder around it', () {
      final doc = TodoDocument.parse(source);
      final kept = TodoDocument.parse(
        doc.deleteCategory(folder(doc, 'Someday'), keepTasks: true),
      );
      expect(kept.source, isNot(contains('Someday')));
      expect(
        kept.tasks.firstWhere((t) => t.title == 'Learn sitar').group.headings,
        ['Inbox'],
      );
      final gone = doc.deleteCategory(folder(doc, 'Inbox'));
      expect(gone, isNot(contains('[] Buy tea')));
      expect(gone, isNot(contains('Learn sitar')));
      expect(gone, contains('===Errands===\n[] Post letter'));
    });

    test('deleting a list takes its separator, so the next list stays', () {
      final doc = TodoDocument.parse(source);
      final first = TodoDocument.parse(
        doc.deleteCategory(doc.groups.firstWhere((g) => g.list == 'Home')),
      );
      expect(first.listNames, ['Work']);
      expect(first.source, startsWith('Work\n'));
      final last = TodoDocument.parse(
        doc.deleteCategory(doc.groups.firstWhere((g) => g.list == 'Work')),
      );
      expect(last.listNames, ['Home']);
      expect(last.source, isNot(contains('---')));
    });
  });

  Future<TodoController> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final model = TodoController()..loadPreview(source);
    await tester.pumpWidget(PlainTasksApp(controller: model));
    await tester.pumpAndSettle();
    return model;
  }

  Future<void> options(WidgetTester tester, String name, String action) async {
    await tester.tap(
      find.descendant(
        of: find.byType(SectionTree),
        matching: find.byTooltip('Options for “$name”'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(action).last);
    await tester.pumpAndSettle();
  }

  testWidgets('a folder can be renamed from the sidebar', (tester) async {
    final model = await open(tester);
    await options(tester, 'Errands', 'Rename');
    await tester.enterText(find.byKey(const ValueKey('rename-field')), 'Shops');
    await tester.tap(find.byKey(const ValueKey('rename-save')));
    await tester.pumpAndSettle();
    expect(model.document.source, contains('===Shops==='));
    expect(model.document.source, isNot(contains('Errands')));
  });

  testWidgets('a folder can be deleted, keeping its tasks', (tester) async {
    final model = await open(tester);
    await options(tester, 'Someday', 'Delete folder');
    expect(find.textContaining('Keep it in “Inbox”'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('delete-keep-tasks')));
    await tester.pumpAndSettle();
    expect(model.document.source, isNot(contains('Someday')));
    expect(find.text('Deleted “Someday”'), findsOneWidget);
    await model.undo();
    expect(model.document.source, source);
  });

  testWidgets('editing a task can move it to another folder', (tester) async {
    final model = await open(tester);
    await tester.tap(find.text('Buy tea').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit task'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('task-title')),
      'Buy oat milk',
    );
    await tester.tap(find.byKey(const ValueKey('task-section')));
    await tester.pumpAndSettle();
    final picker = find.byType(AlertDialog).last;
    await tester.tap(
      find.descendant(of: picker, matching: find.text('Errands')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final moved = model.document.tasks.firstWhere(
      (t) => t.title == 'Buy oat milk',
    );
    expect(moved.group.headings, ['Errands']);
    expect(model.document.tasks.any((t) => t.title == 'Buy tea'), isFalse);
  });

  testWidgets('a new folder can go inside another folder', (tester) async {
    final model = await open(tester);
    await tester.longPress(find.text('Post letter').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move to folder'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('move-new-folder')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('new-folder-name')),
      'Post office',
    );
    await tester.tap(
      find.byWidgetPredicate(
        (w) =>
            w is ListTile &&
            '${w.key}'.contains(RegExp(r'folder-place-\d+-Home/2')),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Location — Home › Errands › Post office'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('new-folder-create')));
    await tester.pumpAndSettle();
    final moved = model.document.tasks.firstWhere(
      (t) => t.title == 'Post letter',
    );
    expect(moved.group.headings, ['Errands', 'Post office']);
  });
}
