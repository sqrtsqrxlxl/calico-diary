import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/document.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/outline_view.dart';
import 'package:kronoblok/apps/plain_tasks/task_editor.dart';

void main() {
  test(
    'form edits preserve unknown metadata and repair explicit links when renaming',
    () {
      const source =
          '<Todo-List>\r\nList\r\n===One===\r\n'
          '  [x] Parent; due 2026-11-03 12:00:00 GMT+0; notify 2026-11-03 09:00:00; custom thing; **;;\r\n'
          '# keep this comment\r\n{List/1 | "Parent"} -> [] Child\r\n';
      final document = TodoDocument.parse(source);
      final text = document.updateTask(
        document.tasks.first,
        title: 'New parent',
        due: '',
        notify: '2026-11-04 08:00:00 GMT+0',
        stars: 5,
      );
      final next = TodoDocument.parse(text);
      expect(next.tasks.first.done, true);
      expect(next.tasks.first.due, isNull);
      expect(next.tasks.first.notify, '2026-11-04 08:00:00 GMT+0');
      expect(next.tasks.first.stars, 5);
      expect(text, contains('; custom thing;'));
      expect(text, contains('# keep this comment\r\n'));
      expect(
        text,
        startsWith('<Todo-List>\r\nList\r\n===One===\r\n  [x] New parent'),
      );
      expect(next.tasks.last.parent, next.tasks.first);
      expect(next.tasks.last.waiting, false);
    },
  );

  for (final size in [const Size(1280, 800), const Size(390, 844)]) {
    testWidgets(
      'calendar and optional reminder are available in the task form at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final model = TodoController()
          ..loadPreview('Home\n===Tasks===\n[] Tea\n');
        await tester.pumpWidget(PlainTasksApp(controller: model));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Edit task').first);
        await tester.pumpAndSettle();
        expect(find.byType(TaskEditor), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byKey(const ValueKey('task-title')))
              .controller!
              .text,
          'Tea',
        );
        await tester.tap(find.byKey(const ValueKey('task-due')));
        await tester.pumpAndSettle();
        expect(find.byType(DatePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK').last);
        await tester.pumpAndSettle();
        expect(find.byType(TimePickerDialog), findsOneWidget);
        await tester.tap(find.text('OK').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('task-reminder')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK').last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('OK').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('4 stars'));
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        expect(model.document.tasks.single.due, contains('GMT'));
        expect(model.document.tasks.single.notify, contains('GMT'));
        expect(model.document.tasks.single.stars, 4);
        final stars = find.descendant(
          of: find.byType(TaskOutline),
          matching: find.text('★★★★'),
        );
        expect(tester.widget<Text>(stars).style!.color, starGold);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        model.dispose();
      },
    );
  }
}
