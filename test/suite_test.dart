import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/outline_view.dart';
import 'package:kronoblok/suite.dart';
import 'package:kronoblok/workspace.dart';
import 'package:kronoblok/storage.dart';
import 'support/memory_directory.dart';

void main() {
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets(
      'launcher opens both apps, saves in place, and returns to menu at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final root = MemoryDirectory();
        final initial = Journal(file: DataFile(root, 'Time/kronoblok.json'));
        await initial.initialize();
        initial.dispose();
        root.files['Todo/tasks.txt'] =
            '<Todo-List>\nMy Day\n===Tasks===\n[] Buy tea\n';
        final workspace = AppWorkspace();
        await workspace.use(root);
        await tester.pumpWidget(ToolboxApp(workspace: workspace));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Kronoblok'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Food'));
        await tester.tap(find.byKey(const ValueKey('slot-0')));
        await tester.pumpAndSettle();
        expect(
          (jsonDecode(
                    root.files.values.firstWhere(
                      (source) => source.contains('kronoblok_month'),
                    ),
                  )['slots']
                  as Map)
              .length,
          1,
        );
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Plain Tasks'));
        await tester.pumpAndSettle();
        expect(find.text('Buy tea'), findsOneWidget);
        await tester.tap(find.byType(TaskCheck).first);
        await tester.pumpAndSettle();
        expect(root.files['Todo/tasks.txt'], contains('[x] Buy tea'));
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Kronoblok'), findsOneWidget);
        expect(root.files.length, 3);
        expect(tester.takeException(), isNull);
        // The data folder lives in the menu now.
        await tester.tap(find.byTooltip('Menu'));
        await tester.pumpAndSettle();
        expect(find.text('Toolbox'), findsOneWidget);
        await tester.tap(find.text('Data folder'));
        await tester.pumpAndSettle();
        expect(find.text('Time'), findsOneWidget);
        expect(find.text('Todo'), findsOneWidget);
        expect(find.text('Disconnect'), findsNothing);
        expect(find.text('LOCAL COPY'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        workspace.dispose();
      },
    );
  }

  testWidgets('launcher route saves a tapped range into its chosen JSON file', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final root = MemoryDirectory();
    final initial = Journal(file: DataFile(root, 'Time/kronoblok.json'));
    await initial.initialize();
    initial.dispose();
    final workspace = AppWorkspace();
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kronoblok'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('slot-0')));
    await tester.tap(find.byKey(const ValueKey('slot-7')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Range'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    expect(
      (jsonDecode(
                root.files.values.firstWhere(
                  (source) => source.contains('kronoblok_month'),
                ),
              )['slots']
              as Map)
          .length,
      8,
    );
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Kronoblok'));
    await tester.pumpAndSettle();
    expect(find.text('4h'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
    workspace.dispose();
  });
}
