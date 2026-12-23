import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';
import 'package:kronoblok/apps/plain_tasks/outline_view.dart';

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
      // One task can be checked; the other waits for it.
      expect(find.byType(TaskCheck), findsOneWidget);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
      expect(find.text('A little more focus.'), findsNothing);
      expect(find.text('A little clarity, one line at a time.'), findsNothing);
      expect(find.text('PREVIEW · TRY YOUR SCRATCH PAD'), findsNothing);
      if (size.width >= 780) {
        expect(
          tester
              .widget<Text>(find.byKey(const ValueKey('current-list-title')))
              .data,
          'My list',
        );
      } else {
        expect(find.text('Plain Tasks'), findsOneWidget);
      }
      final upcomingStyle = DefaultTextStyle.of(
        tester.element(find.text('Brew tea')),
      ).style;
      final activeStyle = DefaultTextStyle.of(
        tester.element(find.text('Buy tea')),
      ).style;
      expect(upcomingStyle.fontSize, lessThan(activeStyle.fontSize!));
      await tester.tap(find.byType(TaskCheck).first);
      // The ticked task pops and slides away before the file changes.
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Buy tea'), findsOneWidget);
      expect(
        DefaultTextStyle.of(
          tester.element(find.text('Buy tea')),
        ).style.decoration,
        TextDecoration.lineThrough,
      );
      expect(model.document.source, contains('[] Buy tea'));
      await tester.pumpAndSettle();
      expect(model.document.source, contains('[x] Buy tea'));
      // Finished tasks leave To do for good; the next one moves up.
      expect(find.text('Buy tea'), findsNothing);
      expect(find.text('Brew tea'), findsOneWidget);
      expect(find.byType(TaskCheck), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, 'missing');
      await tester.pumpAndSettle();
      expect(find.text('No matching tasks.'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '');
      await tester.tap(find.byTooltip('New task'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(1), 'Buy coffee');
      await tester.tap(find.text('Add task').last);
      await tester.pumpAndSettle();
      expect(find.text('Buy coffee'), findsOneWidget);
      await tester.tap(find.text('Buy coffee'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('task-title')),
        'Buy coffee beans',
      );
      await tester.enterText(
        find.byKey(const ValueKey('task-description')),
        'Whole beans\nFrom the market',
      );
      await tester.tap(find.byTooltip('3 stars'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(
        model.document.source,
        contains(
          '[] Buy coffee beans; ***\n  > Whole beans\n  > From the market\n',
        ),
      );
      expect(find.text('Whole beans\nFrom the market'), findsOneWidget);
      expect(find.text('Buy coffee beans'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    });
  }
}
