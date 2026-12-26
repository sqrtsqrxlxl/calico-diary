import 'dart:io';
import 'dart:ui' as ui;

import 'package:calico/apps/daymark/model.dart';
import 'package:calico/calendar.dart';
import 'package:calico/suite.dart';
import 'package:calico/theme.dart';
import 'package:calico/weekend/desk.dart';
import 'package:calico/weekend/issue.dart';
import 'package:calico/weekend/pack.dart';
import 'package:calico/weekend/view.dart';
import 'package:calico/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/memory_directory.dart';

/// Set to a folder to keep a picture of every view. Everything in them is made
/// up.
final shots = Platform.environment['CALICO_SHOTS'];

Future<void> loadFonts() async {
  Future<void> load(String family, Iterable<File> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(file.readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }

  await load('Nunito', [
    for (final file in Directory('assets/fonts').listSync().whereType<File>())
      if (file.uri.pathSegments.last.startsWith('Nunito-')) file,
  ]);
  await load('Montserrat', [
    for (final file in Directory('assets/fonts').listSync().whereType<File>())
      if (file.path.contains('Montserrat-') && file.path.endsWith('.ttf')) file,
  ]);
  // Not in the app: these are on the computer or phone.
  for (final (name, file) in const [
    ('Yu Gothic UI', 'YuGothB.ttc'),
    ('Microsoft YaHei UI', 'msyhbd.ttc'),
  ]) {
    final font = File('C:/Windows/Fonts/$file');
    if (shots != null && font.existsSync()) await load(name, [font]);
  }
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}'
    '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) await load('MaterialIcons', [icons]);
}

Story told(String rule, String text, {String? followUp}) => Story(
  rule: rule,
  subject: text,
  cut: rule,
  variant: '$rule.1',
  text: text,
  evidence: text,
  followUp: followUp,
);

Issue issue(DateTime monday, List<Story> stories, {DateTime? from}) => Issue(
  monday: monday,
  zone: 'UTC',
  publishedAt: addDays(monday, 7),
  stories: stories,
  observed: true,
  coveredFrom: from,
);

/// Four closed weeks before the one [now] is in, the latest with five stories.
List<Issue> sample(DateTime now) {
  DateTime week(int ago) => addDays(dayOf(now), 1 - now.weekday - 7 * ago);
  return [
    issue(week(1), [
      told(
        'tally_zero',
        '“Biscuits left” rose twelve times in succession. Then it fell twelve '
            'times in succession. All 24 moves were a single unit. For those '
            "just joining us, you haven't missed a thing.",
      ),
      told(
        'task_return',
        'Correction. “Descale the kettle” is back on the list.',
        followUp: dayText(week(2)),
      ),
      told(
        'task_moves',
        '“Email the landlord” has moved 6 times. At this point it qualifies '
            'as touring theatre.',
      ),
      told(
        'media_burst',
        'You added 7 titles in ten minutes. Several are still getting their '
            'coats off.',
      ),
      told(
        'tag_run',
        '“Crochet” took the 22:30 slot on 6 days. The repeats are doing well.',
      ),
    ]),
    issue(week(2), [
      told(
        'quiet',
        "A quiet week at the news desk. We've kept the date at the top.",
      ),
    ]),
    issue(week(3), [
      told(
        'day_100',
        '“Sourdough starter” reached day 100. Only 99 days had to pass. '
            'Excellent use of day one.',
      ),
      told(
        'meigen_last',
        'On 1 December, “Last one” returned for two encores.',
      ),
      told(
        'meigen_repeat',
        '“何事も、なるようになる。” ran on 3 separate days. It has been picked up for syndication.',
      ),
      told(
        'task_moves',
        'This week “打扫房间 No. 2” made 5 moves. None was the finishing move.',
      ),
    ]),
    issue(week(4), [
      told(
        'task_names',
        '“Tidy the shed” got a new name 3 times this week. Same job, though.',
      ),
    ], from: addDays(week(4), 2)),
  ];
}

String dayText(DateTime day) => day.toIso8601String().substring(0, 10);

void main() {
  test('dates are said once where they can be', () {
    String dates(DateTime monday) => issueDates(issue(monday, const []));
    expect(dates(DateTime.utc(2026, 12, 14)), '14–20 December 2026');
    expect(dates(DateTime.utc(2026, 11, 30)), '30 November – 6 December 2026');
    expect(
      dates(DateTime.utc(2026, 12, 28)),
      '28 December 2026 – 3 January 2027',
    );
  });

  test('the hook is the first sentence, whatever it quotes', () {
    expect(splitHook('“Ask Dr. Who” moved. Twice.'), (
      '“Ask Dr. Who” moved.',
      'Twice.',
    ));
    expect(splitHook('Only 4.5 stars'), ('Only 4.5 stars', ''));
    expect(splitHook('Correction. “A. B.” is back. Again.'), (
      'Correction. “A. B.” is back.',
      'Again.',
    ));
    // A saved line is printed word for word, stray quotation marks and all.
    expect(splitHook('“Well. “No. Why” ran on 3 days. Twice.'), (
      '“Well. “No. Why” ran on 3 days.',
      'Twice.',
    ));
    expect(splitHook('“So.” Yes. No” ran on 3 days. Twice.'), (
      '“So.” Yes. No” ran on 3 days.',
      'Twice.',
    ));
  });

  test('figures stand out, but not those in names, dates and times', () {
    List<String> figures(String hook) => [
      for (final (part, strong) in emphasise(hook))
        if (strong) part,
    ];
    expect(figures('“Read 12 books” has moved 6 times.'), ['6']);
    expect(figures('12 December has 4 occasions booked.'), ['4']);
    expect(figures('At 22:30 on 6 days, the diary says “x”.'), ['6']);
    expect(figures('Dropped, 4.25 to 3.5.'), ['4.25', '3.5']);
    expect(figures('The delivery was -3.'), ['-3']);
    expect(figures('“Tea” rose twelve times in succession.'), ['twelve times']);
  });

  test('every line of the pack is only split, never reworded', () {
    final pack = CopyPack.decode(
      File('assets/weekend/weekend-update.en-GB.json').readAsStringSync(),
    );
    const names = {'title', 'tag', 'counter', 'quote'};
    const words = {
      'date': '3 December',
      'weekday': 'Wednesday',
      'time': '22:30',
    };
    var lines = 0;
    for (final MapEntry(key: set, value: variants) in pack.sets.entries) {
      for (final variant in variants) {
        final fields = {
          for (final field in names) field: '“Dr. 7? No. 8! 日本。”',
          ...words,
          for (final m in RegExp(r'\{(\w+)\}').allMatches(variant.text))
            if (!names.contains(m[1]) && !words.containsKey(m[1])) m[1]!: '42',
        };
        final text = fill(variant.text, fields)!;
        final (hook, punch) = splitHook(text);
        expect(punch.isEmpty ? hook : '$hook $punch', text);
        expect(emphasise(hook).map((part) => part.$1).join(), hook);
        for (final (part, strong) in emphasise(hook)) {
          if (strong) {
            expect(
              ['42', '24', '100', '99', 'twelve times', 'three times'],
              contains(part),
              reason: '$set: $text',
            );
          }
        }
        expect(
          RegExp('“').allMatches(hook).length,
          RegExp('”').allMatches(hook).length,
          reason: text,
        );
        lines++;
      }
    }
    expect(lines, greaterThan(150));
  });

  testWidgets('nothing begins until the newspaper is opened', (tester) async {
    final root = MemoryDirectory();
    root.files['Daymark/daymark.json'] = const DaymarkDocument().encode();
    final workspace = AppWorkspace();
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    expect(root.files, hasLength(1));
    await tester.tap(find.byTooltip(weekendTitle));
    await tester.pumpAndSettle();
    expect(find.textContaining('First issue on Monday'), findsOne);
    expect(find.text('Issues'), findsNothing);
    expect(root.files, contains('$weekendFolder/weekend-update.json'));
    await tester.pumpWidget(const SizedBox());
  });

  for (final (device, size) in const [
    ('phone', Size(390, 844)),
    ('desktop', Size(1280, 800)),
  ]) {
    for (final (look, theme) in const [
      ('light', 'lavender-haze'),
      ('dark', 'midnight-galaxy'),
    ]) {
      testWidgets('the newspaper on a $device in $look', (tester) async {
        await tester.runAsync(loadFonts);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        setPalette(paletteById(theme));
        addTearDown(() => setPalette(paletteById('lavender-haze')));

        final now = DateTime.now();
        final issues = sample(now);
        final root = MemoryDirectory();
        for (final issue in issues) {
          root.files['$weekendFolder/Issues/${issue.key}.json'] = issue
              .encode();
        }
        root.files['$weekendFolder/weekend-update.json'] = WeekendSettings(
          startedAt: addDays(issues.last.monday, 2),
          zone: 'UTC',
        ).encode();
        final workspace = AppWorkspace();
        await workspace.use(root);
        final frame = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: frame,
            child: ToolboxApp(workspace: workspace),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> shoot(String name) async {
          expect(tester.takeException(), isNull, reason: name);
          if (shots == null) return;
          await tester.runAsync(() async {
            final image =
                await (frame.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            File('$shots/$name-$device-$look.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }

        await shoot('home');
        await tester.tap(find.byTooltip(weekendTitle));
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          for (final element in find.byType(Image).evaluate()) {
            await precacheImage((element.widget as Image).image, element);
          }
          await precacheImage(
            const AssetImage('assets/weekend/look/title-background.jpg'),
            tester.element(find.byType(WeekendPage)),
          );
        });
        await tester.pumpAndSettle();
        final wide = size.width >= 720;
        expect(find.text('Issues'), findsOne);
        expect(find.textContaining('Biscuits left'), findsOne);
        await shoot('latest');

        Future<void> choose(Issue issue) async {
          if (!wide) {
            await tester.tap(find.byKey(const ValueKey('issue-bar')));
            await tester.pumpAndSettle();
          }
          if (issue == issues[1]) await shoot('choosing');
          await tester.tap(find.byKey(ValueKey('issue-${issue.key}')));
          await tester.pumpAndSettle();
          expect(find.byType(Drawer), findsNothing);
        }

        final report = find.textContaining('Our earlier report');
        await tester.ensureVisible(report);
        await tester.pumpAndSettle();
        await shoot('scrolled');
        await tester.tap(report);
        await tester.pumpAndSettle();
        expect(find.textContaining('A quiet week'), findsOne);
        expect(find.textContaining('Biscuits left'), findsNothing);
        await choose(issues[1]);
        expect(find.textContaining('A quiet week'), findsOne);
        await shoot('quiet');
        await choose(issues[2]);
        await shoot('names');
        await choose(issues.last);
        expect(find.textContaining('Covers from Wednesday'), findsOne);
        await shoot('partial');
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        expect(find.text('Print lines from Meigen'), findsOne);
        await shoot('settings');
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Kronoblok'), findsOne);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final (width, scale) in const [
    (320.0, 2.0),
    (740.0, 1.0),
    (740.0, 2.0),
  ]) {
    testWidgets('fits a width of $width at $scale times the type', (
      tester,
    ) async {
      await tester.runAsync(loadFonts);
      tester.view.physicalSize = Size(width, 600);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final root = MemoryDirectory();
      final old = issue(DateTime.utc(2026, 11, 30), [
        told('task_moves', '“${'W' * 79}…” moved 12 times. ${'So. ' * 40}'),
      ]);
      root.files['$weekendFolder/Issues/${old.key}.json'] = old.encode();
      root.files['$weekendFolder/Issues/2026-11-23.json'] = 'cut off';
      root.files['$weekendFolder/weekend-update.json'] = WeekendSettings(
        startedAt: DateTime.now(),
        zone: 'UTC',
      ).encode();
      final workspace = AppWorkspace();
      await workspace.use(root);
      await tester.pumpWidget(ToolboxApp(workspace: workspace));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip(weekendTitle));
      await tester.pumpAndSettle();
      if (width < 720) {
        await tester.tap(find.byKey(const ValueKey('issue-bar')));
        await tester.pumpAndSettle();
      }
      expect(find.textContaining('2026-11-23 cannot be read'), findsOne);
      await tester.tap(find.byKey(ValueKey('issue-${old.key}')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
