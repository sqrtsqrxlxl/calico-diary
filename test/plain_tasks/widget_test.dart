import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';

void main() {
  for (final size in [const Size(1280, 800), const Size(390, 844)]) {
    testWidgets('navigation, search and task creation at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final model = TodoController()
        ..loadPreview('My list\n===Tasks===\n[] Buy tea\n-> [] Brew tea\n');
      await tester.pumpWidget(PlainTasksApp(controller: model));
      await tester.pumpAndSettle();
      expect(find.text('Buy tea'), findsOneWidget);
      expect(find.text('Brew tea'), findsOneWidget);
      expect(find.byTooltip('Edit task'), findsNWidgets(2));
      expect(find.text('A little more focus.'), findsNothing);
      expect(find.text('A little clarity, one line at a time.'), findsNothing);
      expect(find.text('PREVIEW · TRY YOUR SCRATCH PAD'), findsNothing);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('current-list-title')))
            .data,
        'My list',
      );
      final upcomingStyle = DefaultTextStyle.of(
        tester.element(find.text('Brew tea')),
      ).style;
      final activeStyle = DefaultTextStyle.of(
        tester.element(find.text('Buy tea')),
      ).style;
      expect(upcomingStyle.fontSize, lessThan(activeStyle.fontSize!));
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();
      expect(find.text('Buy tea'), findsOneWidget);
      expect(
        DefaultTextStyle.of(
          tester.element(find.text('Buy tea')),
        ).style.decoration,
        TextDecoration.lineThrough,
      );
      expect(find.text('Brew tea'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'missing');
      await tester.pumpAndSettle();
      expect(find.text('No matching tasks.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.tap(find.widgetWithIcon(FilledButton, Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Buy coffee');
      await tester.tap(find.text('Add task').last);
      await tester.pumpAndSettle();
      expect(find.text('Buy coffee'), findsOneWidget);
      await tester.tap(find.byTooltip('Edit task').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('task-title')),
        'Buy coffee beans',
      );
      await tester.tap(find.byTooltip('3 stars'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(model.document.source, contains('[] Buy coffee beans; ***'));
      expect(find.text('Buy coffee beans'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    });
  }
}
