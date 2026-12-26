import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:calico/apps/daymark/model.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/calendar.dart';
import 'package:calico/model.dart';
import 'package:calico/suite.dart';
import 'package:calico/theme.dart';
import 'package:calico/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/memory_directory.dart';

/// Set to a folder to keep a picture of every screen the sweep visits.
final shots = Platform.environment['CALICO_SHOTS'];

Future<void> loadFonts() async {
  for (final (family, files) in [
    ('Nunito', ['Nunito']),
    ('Calico Rounded SC', ['CalicoRoundedSC-600', 'CalicoRoundedSC-800']),
    ('Calico Rounded TC', ['CalicoRoundedTC-600', 'CalicoRoundedTC-800']),
    ('Calico Rounded JP', ['CalicoRoundedJP-600', 'CalicoRoundedJP-800']),
  ]) {
    final loader = FontLoader(family);
    for (final file in Directory('assets/fonts').listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last;
      if (files.any(name.startsWith) && !name.endsWith('.txt')) {
        loader.addFont(file.readAsBytes().then((b) => ByteData.sublistView(b)));
      }
    }
    await loader.load();
  }
  final icons = File(
    '${Platform.environment['FLUTTER_ROOT']}'
    '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(icons.readAsBytes().then((b) => ByteData.sublistView(b)));
    await loader.load();
  }
}

void main() {
  tearDown(() => setLanguage(Language.english));

  test('dates follow the language', () {
    final day = DateTime(2027, 1, 4);
    String all() => [
      mediumDate(day),
      longDate(day),
      plainDate(day),
      monthAndYear(day),
      dayRange(day, DateTime(2027, 1, 10)),
      dayRange(DateTime(2027, 1, 28), DateTime(2027, 2, 3)),
      shortDateWithWeekday(day, now: DateTime(2027, 5)),
    ].join(' | ');
    expect(
      all(),
      'Mon 4 Jan 2027 | Monday, 4 January 2027 | 4 January 2027 | '
      'January 2027 | 4 – 10 January | 28 January – 3 February | Mon 4 Jan',
    );
    setLanguage(Language.chinese);
    expect(
      all(),
      '2027年1月4日（周一） | 2027年1月4日（周一） | 2027年1月4日 | 2027年1月 | '
      '1月4日 – 10日 | 1月28日 – 2月3日 | 1月4日（周一）',
    );
    setLanguage(Language.japanese);
    expect(
      all(),
      '2027年1月4日（月） | 2027年1月4日（月） | 2027年1月4日 | 2027年1月 | '
      '1月4日 – 10日 | 1月28日 – 2月3日 | 1月4日（月）',
    );
  });

  test('counts read as whole phrases', () {
    String at(int offset, {bool first = false}) =>
        DayCount.date(offset, countFirstDay: first).text;
    expect(at(1), '1 day until');
    expect(at(-2), '2 days since');
    expect(at(1200), '1,200 days until');
    expect(at(0, first: true), 'Today · Day 1');
    expect(tr.taskCount(n: 0), '0 tasks');
    expect(tr.taskCount(n: 1), '1 task');
    for (final language in [Language.chinese, Language.japanese]) {
      setLanguage(language);
      for (final offset in [-1200, -2, -1, 0, 1, 2, 1200]) {
        for (final first in [false, true]) {
          final count = DayCount.date(offset, countFirstDay: first);
          expect(count.text, isNot(matches('[a-z]')), reason: '$count');
          expect(count.text, isNot(contains('null')));
        }
      }
      expect(at(1200), contains('1,200'));
    }
  });

  test('the device language is followed, Traditional never as Simplified', () {
    Language of(List<Locale> wanted) => Language.of(wanted);
    const hant = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
    expect(of(const [Locale('zh', 'CN')]), Language.chinese);
    expect(of(const [Locale('ja', 'JP')]), Language.japanese);
    expect(of(const [Locale('fr'), Locale('ja')]), Language.japanese);
    expect(of(const [Locale('fr')]), Language.english);
    expect(of(const [hant]), Language.english);
    expect(of(const [Locale('zh', 'TW')]), Language.english);
    expect(of(const [hant, Locale('ja')]), Language.japanese);
  });

  test('each language draws shared characters its own way', () {
    setLanguage(Language.chinese);
    expect(cjkFonts().first, 'Calico Rounded SC');
    expect(cjkFonts('名言です').first, 'Calico Rounded JP');
    setLanguage(Language.japanese);
    expect(cjkFonts().first, 'Calico Rounded JP');
    expect(cjkFonts(), contains('Calico Rounded TC'));
  });

  test('what is stored does not depend on the language', () {
    String files() {
      final tasks = TodoDocument.parse(
        '<Todo-List>\n\nMy Day\n\n===Tasks===\n[] Tea\n\n</Todo-List>\n',
      );
      return [
        presets.keys.join(),
        for (final name in presets.keys)
          presetTags(name).map((tag) => tag.id).join(),
        for (final repeat in Repeat.values) repeat.id,
        for (final group in tasks.groups) group.list,
        stamp(DateTime.utc(2027)),
      ].join('|');
    }

    final english = files();
    setLanguage(Language.japanese);
    expect(files(), english);
    expect(presetTags('Everyday').first.name, isNot('Sleep'));
  });

  test('a message a language lacks falls back to English', () {
    final words = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync());
    setLanguage(Language.chinese);
    expect(tr.emojiSmileys, words['emojiSmileys']);
  });

  testWidgets('the language is chosen in the menu and applied at once', (
    tester,
  ) async {
    final workspace = AppWorkspace();
    await workspace.use(MemoryDirectory());
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(tr.homeMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-card')));
    await tester.pumpAndSettle();
    expect(find.text('Use system language'), findsOneWidget);
    expect(find.text('简体中文'), findsOneWidget);
    expect(find.textContaining('繁'), findsNothing);
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(find.text('言語'), findsOneWidget);
    expect(find.text(tr.homeKronoblok), findsOneWidget);
    expect(find.text('Time log in 30-minute blocks'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    workspace.dispose();
  });

  for (final language in Language.values) {
    for (final (device, size) in const [
      ('phone', Size(360, 740)),
      ('desktop', Size(1280, 800)),
    ]) {
      testWidgets('every screen fits in ${language.id} on a $device', (
        tester,
      ) async {
        await tester.runAsync(loadFonts);
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        setLanguage(language);
        final now = DateTime.now();
        final root = MemoryDirectory();
        root.files['Daymark/daymark.json'] = DaymarkDocument(
          entries: [
            for (final (i, title) in const [
              'Ariake live',
              '骨の日直角海',
              '发布会',
              '誕生日',
            ].indexed)
              Daymark(
                id: '$i',
                title: title,
                createdAt: '2026-12-01T00:00:00.000Z',
                style: CountStyle.values[i % 3],
                resettable: i == 3,
                repeat: i == 1 ? Repeat.yearly : Repeat.none,
                date: i == 3 ? null : addDays(dayOf(now), 40 * i - 30),
                countFirstDay: i == 2,
              ),
          ],
        ).encode();
        root.files['Tally/tally.json'] =
            '{"schema":1,"app":"tally","counters":[{"id":"c","name":"Water",'
            '"unit":"litres","step":"0.25",'
            '"createdAt":"2026-12-01T00:00:00.000Z","changes":['
            '{"id":"x","at":"2026-12-26T09:00:00.000Z","amount":"1234.75"}]}]}';
        root.files['Meigen/meigen.md'] =
            '- ${stamp(now).replaceFirst('Z', '+00:00')} · 名言です。骨 '
            '<!-- 0123456789abcdef0123456789abcdef -->\n';
        root.files['Plain Tasks/tasks.txt'] =
            '<Todo-List>\n\nMy Day\n\n===Tasks===\n\n[] Tea\n[x] 牛乳を買う\n\n'
            'Home\n\n===Errands===\n\n[] 骨头汤\n\n</Todo-List>\n';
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

        var number = 0;
        Future<void> look(String name) async {
          final problem = tester.takeException();
          expect(problem, isNull, reason: '$name, ${language.id}, $device');
          number++;
          if (shots == null) return;
          await tester.runAsync(() async {
            final image =
                await (frame.currentContext!.findRenderObject()!
                        as RenderRepaintBoundary)
                    .toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final id = '$number'.padLeft(2, '0');
            File('$shots/${language.id}-$device-$id-$name.png')
              ..parent.createSync(recursive: true)
              ..writeAsBytesSync(bytes!.buffer.asUint8List());
          });
        }

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pump();
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        Future<void> back() async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }

        Future<void> open(String app) async {
          await tester.dragUntilVisible(
            find.text(app).hitTestable(),
            find.byType(ListView).first,
            const Offset(0, -150),
          );
          await tester.tap(find.text(app));
          await tester.pumpAndSettle();
          await look(app);
        }

        Future<void> home() async {
          await tester.tap(find.byTooltip(tr.homeHome).last);
          await tester.pumpAndSettle();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
        }

        await look('home');
        await tap(find.byTooltip(tr.homeMenu));
        await look('menu');
        await tap(find.byKey(const ValueKey('theme-card')));
        await look('themes');
        await back();
        await tap(find.byTooltip(tr.homeMenu));
        await tap(find.byKey(const ValueKey('language-card')));
        await look('languages');
        await back();

        await open('Kronoblok');
        await tap(find.byTooltip(tr.kronoKronoblokSettings));
        await look('kronoblok-settings');
        await back();
        for (final view in [tr.kronoWeek, tr.commonTags]) {
          await tap(find.text(view).last);
          await look('kronoblok-view');
        }
        await home();

        await open('Plain Tasks');
        await tap(find.byTooltip(tr.widgetNewTask).last);
        await look('new-task');
        await back();
        await home();

        await open('MochaList');
        await tap(find.byTooltip(tr.mediaAddEntry).last);
        await look('add-title');
        await back();
        await home();

        await open('Daymark');
        await tap(find.text('发布会').first);
        await look('daymark');
        await back();
        await tap(find.byTooltip(tr.daymarkAddDaymark).last);
        await look('add-daymark');
        await back();
        await home();

        await open('Tally');
        await tap(find.text('Water').first);
        await look('counter');
        await back();
        await home();

        await open('Meigen');
        await tap(find.text('名言です。骨').first);
        await look('line');
        await back();
        await home();

        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        workspace.dispose();
      });
    }
  }
}
