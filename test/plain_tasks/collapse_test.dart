import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/apps/plain_tasks/outline.dart';
import 'package:calico/apps/plain_tasks/outline_view.dart';

void main() {
  for (final size in [const Size(1280, 800), const Size(390, 844)]) {
    testWidgets(
      'nested sections fold independently and search reveals matches at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const source =
            'List\n===One===\n==Sub==\n=Detail=\n[] Tea\n-> [] Brew\n'
            '===Two===\n[] Coffee\n---\nOther\n===One===\n[] Water\n';
        Future<void> render({String query = ''}) async {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: TaskOutline(
                  entries: buildOutline(
                    TodoDocument.parse(source),
                    search: query,
                  ),
                  searchQuery: query,
                  busy: false,
                  onToggle: (_) {},
                  onEdit: (_) {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        await render();
        expect(find.text('Tea'), findsOneWidget);
        await tester.tap(find.byTooltip('Collapse “Detail”'));
        await tester.pumpAndSettle();
        expect(find.text('Tea'), findsNothing);
        expect(find.text('Brew'), findsNothing);
        expect(find.text('Coffee'), findsOneWidget);
        await tester.tap(find.byTooltip('Collapse “Sub”'));
        await tester.pumpAndSettle();
        expect(find.text('Detail'), findsNothing);
        await tester.tap(find.byTooltip('Collapse “One”').first);
        await tester.pumpAndSettle();
        expect(find.text('Sub'), findsNothing);
        expect(find.text('Coffee'), findsOneWidget);
        expect(find.text('Water'), findsOneWidget);
        await tester.tap(find.byTooltip('Expand “One”'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Expand “Sub”'), findsOneWidget);
        // Reparse/rebuild (like a checkbox save or file reload) keeps fold state.
        await render();
        expect(find.byTooltip('Expand “Sub”'), findsOneWidget);
        await render(query: 'Tea');
        expect(find.text('Tea'), findsOneWidget);
        await render(query: 'no match');
        expect(find.text('No matching tasks.'), findsOneWidget);
        await render();
        expect(find.byTooltip('Expand “Sub”'), findsOneWidget);
        expect(find.text('Tea'), findsNothing);
        await tester.tap(find.byTooltip('Expand “Sub”'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('Expand “Detail”'), findsOneWidget);
        await tester.tap(find.byTooltip('Expand “Detail”'));
        await tester.pumpAndSettle();
        expect(find.text('Tea'), findsOneWidget);
        await tester.tap(find.byTooltip('Collapse “List”'));
        await tester.pumpAndSettle();
        expect(find.text('Tea'), findsNothing);
        expect(find.text('Coffee'), findsNothing);
        expect(find.text('Water'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
