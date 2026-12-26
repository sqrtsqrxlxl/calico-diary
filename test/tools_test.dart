import 'package:calico/apps/daymark/card.dart';
import 'package:calico/apps/daymark/model.dart';
import 'package:calico/apps/daymark/view.dart';
import 'package:calico/apps/meigen/controller.dart';
import 'package:calico/apps/meigen/view.dart';
import 'package:calico/calendar.dart';
import 'package:calico/model.dart' show dayKey;
import 'package:calico/portable.dart';
import 'package:calico/suite.dart';
import 'package:calico/theme.dart';
import 'package:calico/tool_page.dart';
import 'package:calico/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/fake_clock.dart';
import 'support/memory_directory.dart';

const names = [
  'Kronoblok',
  'Plain Tasks',
  'MochaList',
  'Daymark',
  'Tally',
  'Meigen',
];

void size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<AppWorkspace> launch(WidgetTester tester, MemoryDirectory root) async {
  final workspace = AppWorkspace();
  await workspace.use(root);
  await tester.pumpWidget(ToolboxApp(workspace: workspace));
  await tester.pumpAndSettle();
  return workspace;
}

Future<void> goHome(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Home').last);
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Future<void> close(WidgetTester tester, [AppWorkspace? workspace]) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  workspace?.dispose();
}

void main() {
  tearDown(() {
    setPalette(lavenderHaze);
    launchEntry.value = null;
  });

  List<int> rows(WidgetTester tester) {
    final tops = <double, int>{};
    for (final name in names) {
      final top = tester.getTopLeft(find.text(name)).dy.roundToDouble();
      tops[top] = (tops[top] ?? 0) + 1;
    }
    return tops.values.toList();
  }

  testWidgets('six apps in two columns on a phone, all in view', (
    tester,
  ) async {
    size(tester, const Size(390, 844));
    final workspace = await launch(tester, MemoryDirectory());
    expect(rows(tester), [2, 2, 2]);
    for (final name in names) {
      expect(find.text(name).hitTestable(), findsOneWidget, reason: name);
    }
    expect(tester.takeException(), isNull);
    await close(tester, workspace);
  });

  testWidgets('the picker follows the window and the text size', (
    tester,
  ) async {
    size(tester, const Size(1280, 800));
    final workspace = await launch(tester, MemoryDirectory());
    expect(rows(tester), [3, 3]);
    tester.view.physicalSize = const Size(360, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(
      find.text('Meigen').hitTestable(),
      find.byType(ListView),
      const Offset(0, -200),
    );
    expect(tester.takeException(), isNull);
    await close(tester, workspace);
  });

  testWidgets('every app opens from an old folder and comes back; only the '
      'opened ones add a file', (tester) async {
    size(tester, const Size(390, 844));
    final root = MemoryDirectory();
    const tasks = '<Todo-List>\nMy Day\n===Tasks===\n[] Buy tea\n';
    root.files['Todo/tasks.txt'] = tasks;
    final workspace = await launch(tester, root);
    expect(root.files.keys, ['Todo/tasks.txt']);
    for (final (name, path) in [
      ('Daymark', 'Daymark/daymark.json'),
      ('Tally', 'Tally/tally.json'),
      ('Meigen', 'Meigen/meigen.md'),
    ]) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(root.files.keys, contains(path));
      await goHome(tester);
      expect(rows(tester), [2, 2, 2]);
    }
    expect(root.files.length, 4);
    expect(root.files['Todo/tasks.txt'], tasks);

    // The same folder on another device finds the same files.
    final other = AppWorkspace();
    await other.use(root);
    expect(other.candidates[PersonalApp.daymark], ['Daymark/daymark.json']);
    expect(other.candidates[PersonalApp.tally], ['Tally/tally.json']);
    expect(other.candidates[PersonalApp.meigen], ['Meigen/meigen.md']);
    other.dispose();
    await close(tester, workspace);
  });

  testWidgets('Daymark: every Sunday, a bar, then something to reset', (
    tester,
  ) async {
    size(tester, const Size(390, 844));
    final root = MemoryDirectory();
    final workspace = await launch(tester, root);
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    DaymarkDocument saved() =>
        DaymarkDocument.decode(root.files['Daymark/daymark.json']!);
    await tester.tap(find.text('Daymark'));
    await tester.pumpAndSettle();
    expect(find.text('No entries yet'), findsOneWidget);
    await tap(find.text('Add entry'));
    final preview = find.byKey(const ValueKey('count-preview'));
    expect(tester.widget<Text>(preview).data, 'Today');
    final first = find.descendant(
      of: find.byKey(const ValueKey('daymark-first')),
      matching: find.byType(Switch),
    );
    await tap(first);
    expect(tester.widget<Text>(preview).data, 'Today · Day 1');
    await tap(first);
    // The one-off setting goes while it repeats.
    expect(find.text('When the day is over'), findsOneWidget);
    await tap(find.text('Weekly'));
    expect(find.text('When the day is over'), findsNothing);
    await tap(find.byTooltip('Sunday'));
    await tap(find.byTooltip('Less often'));
    expect(find.text('Every 2 weeks'), findsOneWidget);
    await tap(find.byTooltip('More often'));
    await tap(find.text('Bar'));
    expect(find.byType(CountBar), findsOneWidget);
    await tap(find.text('Save'));
    expect(find.text('Enter a title.'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('daymark-title')),
      'Long run',
    );
    await tester.enterText(
      find.byKey(const ValueKey('daymark-note')),
      'Along the canal',
    );
    await tap(find.text('Save'));
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Along the canal'), findsOneWidget);
    expect(find.text('Reset'), findsNothing);
    expect(saved().entries.single.weekdays, {7});
    await tap(find.text('Long run'));
    expect(find.text('Every Sunday'), findsOneWidget);
    await tap(find.byTooltip('Back').last);

    await tap(find.byTooltip('Add entry'));
    await tester.enterText(
      find.byKey(const ValueKey('daymark-title')),
      'Change sheets',
    );
    await tap(
      find.descendant(
        of: find.byKey(const ValueKey('daymark-resettable')),
        matching: find.byType(Switch),
      ),
    );
    expect(find.text('Weekly'), findsNothing);
    await tap(find.text('Save'));
    expect(find.text('Past'), findsOneWidget);
    expect(saved().entries.last.records.length, 1);
    await tester.pump(const Duration(seconds: 2));
    await tap(find.text('Seconds'));
    expect(saved().unit, CountUnit.seconds);
    expect(find.textContaining('since'), findsWidgets);
    await tap(find.text('Days'));

    await tap(find.text('Change sheets'));
    expect(find.text('History'), findsOneWidget);
    expect(find.text('–'), findsNWidgets(2));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 1100)),
    );
    await tap(find.text('Reset').last);
    expect(saved().entries.last.records.length, 2);
    await tap(find.text('Undo'));
    expect(saved().entries.last.records.length, 1);
    expect(tester.takeException(), isNull);
    // Home leaves the whole app, not only this screen.
    await goHome(tester);
    expect(rows(tester), [2, 2, 2]);
    await close(tester, workspace);
  });

  testWidgets('Daymark: archive, restore, and a missing picture', (
    tester,
  ) async {
    size(tester, const Size(390, 844));
    final root = MemoryDirectory();
    root.files['Daymark/daymark.json'] = DaymarkDocument(
      entries: [
        Daymark(
          id: 'a',
          title: 'Kobe',
          createdAt: '2026-12-01T00:00:00.000Z',
          date: addDays(dayOf(DateTime.now()), 5),
          color: 0xff112233,
          image: 'images/gone.jpg',
        ),
      ],
    ).encode();
    final workspace = await launch(tester, root);
    await tester.tap(find.text('Daymark'));
    await tester.pumpAndSettle();
    expect(find.text('days until'), findsOneWidget);
    final title = tester.widget<Text>(find.text('Kobe'));
    expect(title.style!.color, Colors.white);
    await tester.tap(find.text('Kobe'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Archive'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    expect(find.byType(DaymarkCard), findsNothing);
    await tester.tap(find.byTooltip('Archive'));
    await tester.pumpAndSettle();
    expect(find.text('Kobe'), findsOneWidget);
    await tester.tap(find.byTooltip('Restore'));
    await tester.pumpAndSettle();
    expect(find.text('No archived entries'), findsOneWidget);
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    expect(find.text('Kobe'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await close(tester, workspace);
  });

  testWidgets('Tally: quick taps, a custom amount and undo', (tester) async {
    size(tester, const Size(390, 844));
    final workspace = await launch(tester, MemoryDirectory());
    await tester.tap(find.text('Tally'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add counter'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('counter-name')), 'Beer');
    await tester.enterText(find.byKey(const ValueKey('counter-step')), '0.5');
    await tester.enterText(find.byKey(const ValueKey('counter-unit')), 'pint');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    String total() => tester
        .widget<Text>(
          find
              .byWidgetPredicate(
                (w) => w is Text && '${w.key}'.contains('total-'),
              )
              .last,
        )
        .textSpan!
        .toPlainText();
    expect(total(), '0 pint');
    final plus = find.byTooltip('Add 0.5 pint');
    await tester.tap(plus);
    await tester.tap(plus);
    await tester.tap(find.byTooltip('Subtract 0.5 pint'));
    await tester.pumpAndSettle();
    expect(total(), '0.5 pint');
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(total(), '1 pint');

    await tester.tap(find.text('Beer'));
    await tester.pumpAndSettle();
    final amount = find.byKey(const ValueKey('tally-amount'));
    await tester.enterText(amount, '2.25');
    await tester.tap(find.byTooltip('Take away'));
    await tester.pumpAndSettle();
    expect(total(), '\u22121.25 pint');
    expect(tester.widget<TextField>(amount).controller!.text, '');
    await tester.enterText(amount, 'lots');
    await tester.tap(find.byTooltip('Add'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Enter a number'), findsOneWidget);
    expect(total(), '\u22121.25 pint');
    expect(tester.takeException(), isNull);
    await close(tester, workspace);
  });

  group('Meigen', () {
    late MemoryDirectory root;
    late FakeClock clock;
    late MeigenController model;

    Future<void> visit(WidgetTester tester) async {
      model = MeigenController(
        DataFile(root, 'Meigen/meigen.md'),
        clock: clock,
      );
      await model.initialize();
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: MeigenHome(
            key: UniqueKey(),
            controller: model,
            onApps: () {},
            onDataFolder: () {},
          ),
        ),
      );
      await tester.pump();
    }

    setUp(() {
      root = MemoryDirectory();
      clock = FakeClock(DateTime.utc(2026, 12, 26, 17, 41, 30));
    });

    final field = find.byKey(const ValueKey('meigen-line'));
    final publish = find.text('Publish quote');

    testWidgets('one line a visit, then the wait, then a new visit', (
      tester,
    ) async {
      size(tester, const Size(390, 844));
      await visit(tester);
      await tester.tap(publish);
      await tester.pump();
      expect(find.text('Enter some text.'), findsOneWidget);
      await tester.enterText(field, 'Tea first');
      await tester.tap(publish);
      await tester.tap(publish, warnIfMissed: false);
      await tester.pump();
      await tester.pump();
      expect(model.document.lines.length, 1);
      expect(field, findsNothing);
      expect(find.text('60:00'), findsNothing);
      expect(find.text('1:00:00'), findsOneWidget);
      expect(find.text('Next entry available at 18:41'), findsOneWidget);

      // Left open for over an hour, this visit still had its line.
      clock.pass(const Duration(minutes: 61));
      await tester.pump(const Duration(seconds: 1));
      expect(field, findsNothing);
      expect(find.text('Reopen Meigen to write another line.'), findsOneWidget);
      await visit(tester);
      expect(field, findsOneWidget);
      expect(find.text('Tea first'), findsOneWidget);
      await close(tester);
    });

    testWidgets('an emoji, colour and pattern go with the line', (
      tester,
    ) async {
      size(tester, const Size(390, 844));
      await visit(tester);
      expect(find.byTooltip('Waves'), findsNothing);
      await tester.tap(find.byTooltip('Emoji, colour and pattern'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Emoji'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Food and drink'));
      await tester.pumpAndSettle();
      expect(find.text('🍇'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'cloud rain');
      await tester.pumpAndSettle();
      await tester.tap(find.text('🌧️'));
      await tester.pumpAndSettle();
      expect(find.text('Choose an emoji'), findsNothing);
      await tester.tap(find.byTooltip('Waves'));
      await tester.pump();
      await tester.enterText(field, 'Rain again');
      await tester.tap(publish);
      await tester.pump();
      await tester.pump();
      final line = model.document.visible.single;
      expect((line.style.emoji, line.style.pattern), ('🌧️', 'waves'));
      expect(find.text('🌧️'), findsOneWidget);
      expect(find.byTooltip('Waves'), findsNothing);
      expect(tester.takeException(), isNull);
      await close(tester);
    });

    testWidgets('a failed save keeps the words and can be tried again', (
      tester,
    ) async {
      await visit(tester);
      root.writeBlocked = true;
      await tester.enterText(field, 'Tea first');
      await tester.tap(publish);
      await tester.pump();
      await tester.pump();
      expect(find.textContaining("Your line wasn't saved."), findsOneWidget);
      expect(find.text('Tea first'), findsOneWidget);
      root.writeBlocked = false;
      await tester.tap(publish);
      await tester.pump();
      await tester.pump();
      expect(model.document.visible.single.text, 'Tea first');
      await close(tester);
    });

    testWidgets('a pasted verse is refused and typing is kept', (tester) async {
      await visit(tester);
      await tester.enterText(field, 'Mine');
      await tester.enterText(field, 'one\ntwo');
      await tester.pump();
      expect(
        find.textContaining('You can only paste one line.'),
        findsOneWidget,
      );
      expect(find.text('Mine'), findsOneWidget);
      // Copying a whole line often brings its line break along.
      await tester.enterText(field, 'one\n');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('one'), findsOneWidget);
      expect(find.textContaining('You can only paste one line.'), findsNothing);
      await close(tester);
    });

    testWidgets('a line syncing in stops this one without losing it', (
      tester,
    ) async {
      await visit(tester);
      final pc = MeigenController(
        DataFile(root, 'Meigen/meigen.md'),
        clock: clock,
      );
      await pc.initialize();
      await pc.submit('From the PC');
      await tester.enterText(field, 'Mine');
      await tester.tap(publish);
      await tester.pump();
      await tester.pump();
      expect(find.text('From the PC'), findsOneWidget);
      expect(find.text('Mine'), findsOneWidget);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
        false,
      );
      clock.pass(const Duration(hours: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(publish);
      await tester.pump();
      await tester.pump();
      expect(model.document.visible.length, 2);
      pc.dispose();
      await close(tester);
    });
  });

  testWidgets('a tapped home-screen widget opens its entry', (tester) async {
    size(tester, const Size(390, 844));
    final messenger = tester.binding.defaultBinaryMessenger;
    String? target;
    messenger.setMockMethodCallHandler(storageChannel, (call) async {
      if (call.method != 'takeLaunchTarget') return null;
      final value = target;
      target = null;
      return value;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(storageChannel, null));
    Future<void> tapWidget(String next) async {
      target = next;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
    }

    final root = MemoryDirectory();
    final today = dayOf(DateTime.now());
    root.files['Daymark/daymark.json'] = DaymarkDocument(
      entries: [
        for (final (id, title) in [('a', 'Exam'), ('b', 'Concert')])
          Daymark(
            id: id,
            title: title,
            createdAt: '2026-12-01T00:00:00.000Z',
            date: parseDay(dayKey(today)),
          ),
      ],
    ).encode();
    const id = '0123456789abcdef0123456789abcdef';
    root.files['Meigen/meigen.md'] =
        '# Meigen\n\n- 2026-12-01T09:00:00.000+00:00 · Tea first <!-- $id -->\n';
    target = 'daymark/b';
    final workspace = await launch(tester, root);
    await tester.pumpAndSettle();
    DaymarkDetail detail() => tester.widget(find.byType(DaymarkDetail));
    expect(detail().id, 'b');
    await tapWidget('daymark/a');
    expect(detail().id, 'a');
    await tapWidget('meigen/$id');
    expect(find.byType(DaymarkDetail), findsNothing);
    expect(find.byKey(const ValueKey('meigen-correction')), findsOneWidget);
    // Something open for editing is never pulled away.
    await tapWidget('daymark/a');
    expect(find.byKey(const ValueKey('meigen-correction')), findsOneWidget);
    await close(tester, workspace);
  });

  testWidgets('an offer to undo goes away by itself and with its app', (
    tester,
  ) async {
    final root = MemoryDirectory();
    root.files['Tally/tally.json'] =
        '{"schema":1,"app":"tally","counters":[{"id":"c","name":"Water",'
        '"unit":"","step":"1","createdAt":"2026-12-01T00:00:00.000Z",'
        '"changes":[]}]}';
    final workspace = await launch(tester, root);
    await tester.tap(find.text('Tally'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add 1'));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
    await tester.tap(find.byTooltip('Add 1'));
    await tester.pumpAndSettle();
    await goHome(tester);
    expect(find.text('Undo'), findsNothing);
    await close(tester, workspace);
  });

  testWidgets('the new tools draw in every theme at a large text size', (
    tester,
  ) async {
    size(tester, const Size(360, 700));
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.binding.setSurfaceSize(null);
    final root = MemoryDirectory();
    root.files['Daymark/daymark.json'] = DaymarkDocument(
      entries: [
        for (final (i, style) in CountStyle.values.indexed)
          Daymark(
            id: '$i',
            title: 'Descale the coffee machine',
            createdAt: '2026-12-01T00:00:00.000Z',
            style: style,
            note: 'A description that also goes on for a while',
            resettable: style != CountStyle.bar,
            date: style != CountStyle.blocks
                ? addDays(dayOf(DateTime.now()), 120)
                : null,
            countFirstDay: true,
            emoji: '☕',
          ),
      ],
    ).encode();
    root.files['Tally/tally.json'] =
        '{"schema":1,"app":"tally","counters":[{"id":"c","name":"Water",'
        '"unit":"litres","step":"0.25","createdAt":"2026-12-01T00:00:00.000Z",'
        '"changes":[{"id":"x","at":"2026-12-26T09:00:00.000Z","amount":"1234.75"}]}]}';
    root.files['Meigen/meigen.md'] =
        '- ${stamp(DateTime.now()).replaceFirst('Z', '+00:00')} · Tea first '
        '<!-- 0123456789abcdef0123456789abcdef -->\n';
    for (final theme in [lavenderHaze, paletteById('midnight-galaxy')]) {
      setPalette(theme);
      final workspace = await launch(tester, root);
      for (final (name, entry) in [
        ('Daymark', 'Descale the coffee machine'),
        ('Tally', 'Water'),
        ('Meigen', 'Tea first'),
      ]) {
        await tester.dragUntilVisible(
          find.text(name).hitTestable(),
          find.byType(ListView),
          const Offset(0, -150),
        );
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text(entry).first);
        await tester.tap(find.text(entry).first);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$name ${theme.label}');
        if (name == 'Meigen') {
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
        }
        await goHome(tester);
      }
      await close(tester, workspace);
    }
  });
}
