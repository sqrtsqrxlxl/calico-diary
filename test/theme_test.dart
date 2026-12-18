import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/suite.dart';
import 'package:kronoblok/theme.dart';
import 'package:kronoblok/workspace.dart';
import 'support/memory_directory.dart';

void main() {
  tearDown(() => setPalette(lavenderHaze));

  test('Lavender Haze is the default and every theme has its own id', () {
    expect(palette.id, 'lavender-haze');
    final ids = toolboxPalettes.map((p) => p.id).toSet();
    expect(ids.length, toolboxPalettes.length);
    expect(toolboxPalettes.length, 17);
    expect(paletteById('no-such-theme'), lavenderHaze);
  });

  testWidgets('the Home menu switches themes, and apps open in the new one', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final root = MemoryDirectory();
    root.files['Todo/tasks.txt'] =
        '<Todo-List>\nMy Day\n===Tasks===\n[] Buy tea\n';
    final workspace = AppWorkspace();
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Lavender Haze'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('theme-card')));
    await tester.pumpAndSettle();
    for (final option in toolboxPalettes) {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('theme-${option.id}')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    final galaxy = find.byKey(const ValueKey('theme-midnight-galaxy'));
    await tester.scrollUntilVisible(
      galaxy,
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(galaxy);
    await tester.pumpAndSettle();
    expect(palette.id, 'midnight-galaxy');
    expect(Theme.of(tester.element(galaxy)).brightness, Brightness.dark);

    Navigator.of(tester.element(galaxy)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plain Tasks'));
    await tester.pumpAndSettle();
    expect(find.text('Buy tea'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  });
}
