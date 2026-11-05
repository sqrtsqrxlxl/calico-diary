import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/document.dart';
import 'package:kronoblok/apps/plain_tasks/outline.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/section_tree.dart';

void main() {
  testWidgets(
    'Add Task can create a category inside its tree picker and save both together',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const original = 'Home\n===Tasks===\n[] Tea\n';
      final model = TodoController()..loadPreview(original);
      await tester.pumpWidget(PlainTasksApp(controller: model));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithIcon(FilledButton, Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('task-title')),
        'Coffee',
      );
      await tester.tap(find.byKey(const ValueKey('task-section')));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add section in Home').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'Shopping',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(model.document.source, original);
      await tester.tap(find.text('Add task').last);
      await tester.pumpAndSettle();
      expect(model.document.tasks.last.title, 'Coffee');
      expect(model.document.tasks.last.group.headings, ['Shopping']);
      expect(model.document.tasks.first.title, 'Tea');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    },
  );

  test(
    'creating nested categories preserves existing heading addresses and closing marker',
    () {
      const source =
          '<Todo-List>\nHome\n===One===\n==Sub==\n[] Tea\n===Two===\n[] Coffee\n---\nWork\n===Things===\n[] Water\n</Todo-List>\n';
      var doc = TodoDocument.parse(source);
      final originalTea = doc.tasks.first.group.address;
      final one = doc.groups.firstWhere((g) => g.address == 'Home/1');
      doc = TodoDocument.parse(doc.addCategory('New sub', parent: one));
      expect(doc.groups.firstWhere((g) => g.address == 'Home/1/2').headings, [
        'One',
        'New sub',
      ]);
      expect(doc.tasks.first.group.address, originalTea);
      expect(doc.tasks[1].group.address, 'Home/2');
      doc = TodoDocument.parse(
        doc.addCategory('Detail', parent: doc.tasks.first.group),
      );
      final detail = doc.groups.firstWhere((g) => g.address == 'Home/1/1/1');
      expect(detail.headings, ['One', 'Sub', 'Detail']);
      expect(
        () => doc.addCategory('Too deep', parent: detail),
        throwsFormatException,
      );
      doc = TodoDocument.parse(
        doc.addCategory('Third', parent: doc.groups.first),
      );
      expect(doc.groups.any((g) => g.address == 'Home/3'), true);
      doc = TodoDocument.parse(doc.addCategory('Personal'));
      expect(doc.groups.last.list, 'Personal');
      expect(doc.source, endsWith('</Todo-List>\n'));
      expect(doc.warnings, isEmpty);
      final tree = categoryTree(doc);
      expect(tree.first.children.first.children.last.title, 'New sub');
      expect(
        buildOutline(
          doc,
          category: 'Home/2',
        ).whereType<OutlineTask>().single.task.title,
        'Coffee',
      );
    },
  );

  testWidgets(
    'sidebar creates lists, sections and nested headings without editing syntax',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = TodoController()
        ..loadPreview('Home\n===Tasks===\n[] Tea\n');
      await tester.pumpWidget(PlainTasksApp(controller: model));
      await tester.pumpAndSettle();
      expect(find.text('Your lists'), findsOneWidget);
      expect(find.text('YOUR LISTS'), findsNothing);
      await tester.tap(find.byTooltip('Add section in Home'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'Errands',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add subheading in Errands'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'Shopping',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(
        model.document.groups.any(
          (g) => g.headings.join('/') == 'Errands/Shopping',
        ),
        true,
      );
      final tree = find.byType(SectionTree);
      await tester.tap(find.descendant(of: tree, matching: find.text('Tasks')));
      await tester.pumpAndSettle();
      expect(find.text('Tea'), findsOneWidget);
      await tester.tap(find.byTooltip('Add list'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'Work',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(model.document.groups.last.list, 'Work');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    },
  );
}
