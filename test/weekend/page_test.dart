import 'dart:io';
import 'dart:ui' as ui;

import 'package:calico/apps/daymark/model.dart';
import 'package:calico/calendar.dart';
import 'package:calico/suite.dart';
import 'package:calico/theme.dart';
import 'package:calico/weekend/desk.dart';
import 'package:calico/weekend/issue.dart';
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

  test('the headline is the first sentence, whatever it quotes', () {
    expect(splitLead('“Ask Dr. Who” moved. Twice.'), (
      '“Ask Dr. Who” moved.',
      'Twice.',
    ));
    expect(splitLead('Only 4.5 stars'), ('Only 4.5 stars', ''));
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
    expect(find.textContaining('The first issue comes out on'), findsOne);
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
        expect(find.text(issueDates(issues.first)), findsOne);
        expect(find.textContaining('Biscuits left'), findsOne);
        await shoot('latest');

        final list = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.byKey(ValueKey('issue-${issues.last.key}')),
          120,
          scrollable: list,
        );
        await tester.pumpAndSettle();
        await shoot('archive');

        await tester.ensureVisible(
          find.byKey(ValueKey('issue-${issues[1].key}')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('issue-${issues[1].key}')));
        await tester.pumpAndSettle();
        expect(find.textContaining('A quiet week'), findsOne);
        await shoot('quiet');
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(ValueKey('issue-${issues.last.key}')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(ValueKey('issue-${issues.last.key}')));
        await tester.pumpAndSettle();
        expect(find.textContaining('onwards'), findsOne);
        await shoot('partial');
        await tester.tap(find.byTooltip('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Kronoblok'), findsOne);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
