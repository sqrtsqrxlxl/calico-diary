import 'dart:io';

import 'package:calico/apps/plain_tasks/main.dart';
import 'package:calico/app.dart';
import 'package:calico/reminder.dart';
import 'package:calico/reminder_settings.dart';
import 'package:calico/storage.dart';
import 'package:calico/suite.dart';
import 'package:calico/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_directory.dart';

class FakeReminders implements Reminders {
  FakeReminders({this.allowed = true});
  bool allowed;
  int minutes = 0;
  int opened = 0;
  final List<int> saved = [];
  @override
  bool get onlyWhileOpen => false;
  @override
  Future<void> start() async {}
  @override
  Future<ReminderStatus> status() async => ReminderStatus(
    minutes: minutes,
    next: minutes == 0 ? null : DateTime.now().add(Duration(minutes: minutes)),
    allowed: allowed,
  );
  @override
  Future<ReminderStatus> set(int value) {
    saved.add(minutes = value);
    return status();
  }

  @override
  Future<void> openSystemSettings() async => opened++;
}

void main() {
  FakeReminders use(FakeReminders fake) {
    final previous = reminders;
    reminders = fake;
    addTearDown(() => reminders = previous);
    return fake;
  }

  Future<void> openSettings(WidgetTester tester, {double width = 390}) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final journal = Journal(file: DataFile(MemoryDirectory(), 'k.json'));
    await journal.initialize();
    await tester.pumpWidget(KronoblokApp(journal: journal));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kronoblok settings'));
    await tester.pumpAndSettle();
    addTearDown(journal.dispose);
  }

  test('intervals read naturally', () {
    expect([30, 60, 150, 240, 720].map(intervalLabel), [
      '30 minutes',
      '1 hour',
      '2.5 hours',
      '4 hours',
      '12 hours',
    ]);
  });

  testWidgets('reminders start off; buttons and the slider set the interval', (
    tester,
  ) async {
    final fake = use(FakeReminders());
    await openSettings(tester, width: 360);
    expect(find.byType(Slider), findsNothing);
    // Its label turns it on too.
    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(fake.saved, [240]);
    expect(find.text('Every 4 hours'), findsOneWidget);
    for (final label in ['1 h', '4 h', '6 h', '12 h']) {
      expect(find.widgetWithText(PillTabs, label), findsOneWidget);
    }
    await tester.tap(find.text('6 h'));
    await tester.pumpAndSettle();
    expect(fake.saved.last, 360);
    expect(find.textContaining('Next reminder'), findsOneWidget);

    final before = fake.saved.length;
    await tester.drag(find.byType(Slider), const Offset(60, 0));
    await tester.pumpAndSettle();
    // Dragging saves once, on release, in half-hour steps.
    expect(fake.saved.length, before + 1);
    expect(fake.saved.last % 30, 0);
    expect(
      find.text('Every ${intervalLabel(fake.saved.last)}'),
      findsOneWidget,
    );

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(fake.saved.last, 0);
    expect(find.byType(Slider), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('blocked notifications are explained, with a way to fix them', (
    tester,
  ) async {
    final fake = use(FakeReminders(allowed: false))..minutes = 60;
    await openSettings(tester);
    expect(find.textContaining('off for calico'), findsOneWidget);
    await tester.tap(find.text('Open notification settings'));
    expect(fake.opened, 1);
    fake.allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('off for calico'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('tapping a reminder goes to Kronoblok, also from another app', (
    tester,
  ) async {
    String? target = 'kronoblok';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      storageChannel,
      (call) async {
        if (call.method != 'takeLaunchTarget') return null;
        final taken = target;
        target = null;
        return taken;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        storageChannel,
        null,
      ),
    );
    final workspace = AppWorkspace();
    final root = MemoryDirectory();
    root.files['tasks.txt'] = '<Todo-List>\nMy Day\n===Tasks===\n[] Tea\n';
    await workspace.use(root);
    await tester.pumpWidget(ToolboxApp(workspace: workspace));
    await tester.pumpAndSettle();
    expect(find.byType(JournalHome), findsOneWidget);

    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Plain Tasks'));
    await tester.pumpAndSettle();
    expect(find.byType(TaskHome), findsOneWidget);
    target = 'kronoblok';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(TaskHome), findsNothing);
    expect(find.byType(JournalHome), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 400));
    workspace.dispose();
  });

  test(
    'the desktop reminder keeps its rhythm and survives a restart',
    () async {
      final folder = await Directory.systemTemp.createTemp('calico-reminder');
      addTearDown(() => folder.delete(recursive: true));
      final file = File('${folder.path}/reminder.json');
      var now = DateTime(2026, 12, 25, 9);
      final shown = <String>[];
      DesktopReminders make() => DesktopReminders(
        file: file,
        clock: () => now,
        notify: (_, body) async => shown.add(body),
      );
      final first = make();
      await first.start();
      await first.set(240);
      now = DateTime(2026, 12, 25, 12, 59);
      await first.check();
      expect(shown, isEmpty);
      now = DateTime(2026, 12, 25, 13, 10);
      await first.check();
      await first.check();
      expect(shown, ['Log your activities since 09:00.']);
      expect((await first.status()).next, DateTime(2026, 12, 25, 17));
      first.stop();

      now = DateTime(2026, 12, 26, 8);
      final second = make();
      await second.start();
      await second.check();
      expect(shown, hasLength(1));
      expect((await second.status()).minutes, 240);
      expect((await second.status()).next, DateTime(2026, 12, 26, 9));
      await second.set(0);
      now = DateTime(2026, 12, 27);
      await second.check();
      expect(shown, hasLength(1));
      second.stop();
    },
  );
}
