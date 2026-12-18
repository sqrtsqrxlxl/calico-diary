import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/main.dart';
import 'package:kronoblok/apps/plain_tasks/outline_view.dart';

void main() {
  // On phones the bar says Plain Tasks; the list title follows on desktop.
  for (final size in [const Size(1280, 800)]) {
    testWidgets('top title follows separate lists while scrolling at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = StringBuffer('My Day\n===Tasks===\n');
      for (var i = 0; i < 25; i++) {
        source.writeln('[] First $i');
      }
      source.write('---\nTitle two\n===Tasks===\n');
      for (var i = 0; i < 20; i++) {
        source.writeln('[] Second $i');
      }
      source.write('---\nShort last list\n===Tasks===\n[] Last task\n');
      final model = TodoController()..loadPreview(source.toString());
      await tester.pumpWidget(PlainTasksApp(controller: model));
      await tester.pumpAndSettle();
      String? title() => tester
          .widget<Text>(find.byKey(const ValueKey('current-list-title')))
          .data;
      expect(title(), 'My Day');
      final scrollable = find
          .descendant(
            of: find.byType(TaskOutline),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Second 10'),
        300,
        scrollable: scrollable,
        maxScrolls: 30,
      );
      await tester.pumpAndSettle();
      expect(title(), 'Title two');
      await tester.drag(find.byType(TaskOutline), const Offset(0, -12000));
      await tester.pumpAndSettle();
      expect(find.text('Last task'), findsOneWidget);
      expect(title(), 'Short last list');
      await tester.drag(find.byType(TaskOutline), const Offset(0, 12000));
      await tester.pumpAndSettle();
      expect(title(), 'My Day');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      model.dispose();
    });
  }
}
