import 'dart:convert';
import 'dart:io';

import 'package:calico/apps/media_log/controller.dart';
import 'package:calico/apps/media_log/model.dart';
import 'package:calico/apps/plain_tasks/controller.dart';
import 'package:calico/apps/plain_tasks/document.dart';
import 'package:calico/portable.dart';
import 'package:calico/weekend/desk.dart';
import 'package:calico/weekend/events.dart';
import 'package:calico/weekend/identity.dart';
import 'package:calico/weekend/issue.dart';
import 'package:calico/weekend/outbox.dart';
import 'package:calico/weekend/zone.dart';
import 'package:calico/workspace.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_clock.dart';
import '../support/memory_directory.dart';

const tasksPath = 'Plain Tasks/tasks.txt', mediaPath = 'MochaList/m.json';
const sources = Sources(tasks: tasksPath, media: mediaPath);

String pack() =>
    File('assets/weekend/weekend-update.en-GB.json').readAsStringSync();

/// One device: its clock, its private folder and its view of the data folder.
class Device {
  Device(this.root, this.clock, {this.private}) {
    desk = WeekendDesk(
      outbox: Outbox(private),
      clock: clock,
      loadPack: () async => pack(),
    );
  }
  final MemoryDirectory root;
  final FakeClock clock;
  final Directory? private;
  late final WeekendDesk desk;

  Future<void> start() async {
    addTearDown(desk.dispose);
    await desk.attach(root);
  }

  Future<TodoController> tasks() async {
    final controller = TodoController();
    addTearDown(controller.dispose);
    await controller.connect(
      WorkspaceTextStore(DataFile(root, tasksPath)),
      remember: false,
    );
    controller.onSaved = (before, after, hint, undo) => desk.record(
      app: plainTasks,
      path: tasksPath,
      before: before,
      after: after,
      hint: hint,
      undo: undo,
    );
    return controller;
  }

  Future<MediaController> media() async {
    final controller = MediaController(DataFile(root, mediaPath));
    addTearDown(controller.dispose);
    await controller.initialize();
    controller.onSaved = (before, after, undo) => desk.record(
      app: mochaList,
      path: mediaPath,
      before: before,
      after: after,
      undo: undo,
    );
    return controller;
  }

  /// Waits for everything handed to the desk so far.
  Future<void> settle() => desk.publish(sources);

  List<WeekendEvent> get log => mergeEvents([
    for (final entry in root.files.entries)
      if (entry.key.startsWith('Weekend Update/Events/'))
        decodeEvents(entry.value),
  ]);
  List<String> get actions => [for (final e in log) e.action];
}

final wednesday = DateTime.utc(2026, 12, 23, 10);

String oldTasks() =>
    'Home\n\n${[for (var i = 0; i < 100; i++) '[] Chore number $i\n'].join()}'
    '\n---\n\nWork\n\n[] Report\n';
String oldMedia() => MediaDocument.empty()
    .copyWith(
      entries: [
        for (var i = 0; i < 50; i++)
          MediaEntry(
            id: '$i',
            title: 'Title $i',
            description: '',
            tagId: 'book',
            status: MediaStatus.planned,
            createdAt: '2026-02-01T00:00:00.000Z',
            updatedAt: '2026-02-01T00:00:00.000Z',
          ),
      ],
    )
    .encode();

void main() {
  late MemoryDirectory root;
  late FakeClock clock;
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    root = MemoryDirectory()
      ..files[tasksPath] = oldTasks()
      ..files[mediaPath] = oldMedia();
    clock = FakeClock(wednesday, offset: ReportingZone('Europe/London').offset);
  });

  TodoTask find(TodoController c, String title) =>
      c.document.tasks.firstWhere((t) => t.title == title);
  Future<void> move(TodoController c, String title, String list) => c.save(
    c.document.source,
    c.document.moveTasks([
      find(c, title),
    ], c.document.groups.firstWhere((g) => g.list == list)),
  );
  Future<void> rename(TodoController c, String from, String to) => c.save(
    c.document.source,
    c.document.source.replaceFirst('] $from\n', '] $to\n'),
    hint: TaskHint(
      edited: c.document.tasks.indexOf(find(c, from)),
      sameOrder: true,
    ),
  );

  test('does nothing at all until the newspaper is opened', () async {
    final device = Device(root, clock);
    await device.start();
    final tasks = await device.tasks();
    await tasks.toggle(tasks.document.tasks.first);
    await device.settle();
    expect(root.files.keys, unorderedEquals([tasksPath, mediaPath]));
  });

  test('an old diary starts quietly, then every change counts once', () async {
    final private = Directory.systemTemp.createTempSync('weekend');
    addTearDown(() => private.deleteSync(recursive: true));
    var device = Device(root, clock, private: private);
    await device.start();
    await device.desk.open(sources);
    expect(device.desk.error, isNull);
    expect(device.desk.settings!.zone, 'Europe/London');
    expect(device.log, isEmpty);

    var tasks = await device.tasks();
    final media = await device.media();
    Future<void> edits(int round) async {
      clock.pass(const Duration(seconds: 1));
      await move(
        tasks,
        round == 1 ? 'Chore number 7' : 'Chore seven',
        round == 1 ? 'Work' : 'Home',
      );
      clock.pass(const Duration(seconds: 1));
      await rename(
        tasks,
        round == 1 ? 'Chore number 7' : 'Chore seven',
        round == 1 ? 'Chore seven' : 'Chore VII',
      );
      final entry = media.document.entries.firstWhere((e) => e.id == '7');
      clock.pass(const Duration(seconds: 1));
      await media.saveEntry(
        MediaEntry.fromJson({
          ...entry.toJson(),
          'tagId': round == 1 ? 'film' : 'book',
          'title': 'Renamed $round',
        }),
      );
      await device.settle();
    }

    await edits(1);
    // Closed and opened again.
    device = Device(root, clock, private: private);
    await device.start();
    tasks = await device.tasks();
    media.onSaved = (before, after, undo) => device.desk.record(
      app: mochaList,
      path: mediaPath,
      before: before,
      after: after,
      undo: undo,
    );
    await edits(2);

    expect(device.desk.error, isNull);
    for (final app in [plainTasks, mochaList]) {
      final mine = device.log.where((e) => e.app == app).toList();
      expect({for (final e in mine) e.id}, hasLength(1), reason: app);
      expect(mine.where((e) => e.action == 'Moved'), hasLength(2));
      expect(mine.where((e) => e.action == 'Renamed'), hasLength(2));
      expect(mine, hasLength(4));
      expect({for (final e in mine) e.atUtc}.length, greaterThan(1));
    }
    expect(private.listSync(), isEmpty);
    expect(jsonEncode(device.log), isNot(contains('Chore')));
    expect(jsonEncode(device.log), isNot(contains('Renamed 1')));
  });

  test('finished, reopened and finished again', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    final media = await device.media();
    for (final status in [
      MediaStatus.finished,
      MediaStatus.planned,
      MediaStatus.finished,
    ]) {
      clock.pass(const Duration(minutes: 1));
      final entry = media.document.entries.firstWhere((e) => e.id == '3');
      await media.saveEntry(
        MediaEntry.fromJson({...entry.toJson(), 'status': status.id}),
      );
    }
    await device.settle();
    expect(
      [for (final e in device.log) e.value],
      ['finished', 'planned', 'finished'],
    );
    expect({for (final e in device.log) e.id}, {'3'});
    // The same events again, as another device's copy of the file.
    final path = root.files.keys.firstWhere((k) => k.contains('/Events/'));
    root.files[path.replaceFirst('.json', '.sync-conflict-1-2-A.json')] =
        root.files[path]!;
    expect(device.log, hasLength(3));
    final tasks = await device.tasks();
    await tasks.toggle(tasks.document.tasks.first);
    await device.settle();
    expect(device.actions, hasLength(4));
    expect(root.files.keys.where((k) => k.contains('conflict')), isEmpty);
  });

  test('undo leaves no trace, and the task keeps its history', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    final tasks = await device.tasks();
    await rename(tasks, 'Report', 'Big report');
    await device.settle();
    final id = device.log.single.id;
    clock.pass(const Duration(seconds: 5));
    await tasks.save(
      tasks.document.source,
      tasks.document.deleteTask(find(tasks, 'Big report')),
    );
    await device.settle();
    expect(device.actions, ['Renamed', 'Deleted']);
    await tasks.undo();
    await device.settle();
    expect(device.actions, ['Renamed']);
    clock.pass(const Duration(seconds: 5));
    await tasks.toggle(find(tasks, 'Big report'));
    await device.settle();
    expect(device.log.last.action, 'Completed');
    expect(device.log.last.id, id);
  });

  test('a save that fails is not an event', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    final tasks = await device.tasks();
    root.files[tasksPath] = '${oldTasks()}[] From elsewhere\n';
    await tasks.toggle(tasks.document.tasks.first);
    expect(tasks.error, isNotNull);
    await device.settle();
    expect(device.log, isEmpty);
  });

  test('a change by another program is a gap, not an event', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    root.files[tasksPath] = root.files[tasksPath]!.replaceFirst(
      '[] Report',
      '[x] Report',
    );
    clock.pass(const Duration(hours: 1));
    final tasks = await device.tasks();
    await tasks.toggle(tasks.document.tasks.first);
    await device.settle();
    expect(device.actions, ['Completed']);
    final state = jsonDecode(root.files['Weekend Update/state.json']!) as Map;
    final gap = (state['gaps'] as List).single as Map;
    expect(gap['ids'], hasLength(1));
    expect(gap['fromUtc'], fullStamp(wednesday));
  });

  test('a change left behind when the log could not be written', () async {
    final private = Directory.systemTemp.createTempSync('weekend');
    addTearDown(() => private.deleteSync(recursive: true));
    var device = Device(root, clock, private: private);
    await device.start();
    await device.desk.open(sources);
    final before = root.files[tasksPath]!;
    final after = before.replaceFirst('[] Report', '[x] Report');
    root.files[tasksPath] = after;
    root.writeBlocked = true;
    await device.desk.record(
      app: plainTasks,
      path: tasksPath,
      before: before,
      after: after,
    );
    expect(device.desk.error, isNotNull);
    expect(private.listSync(), hasLength(1));
    final at = clock.instant;
    root.writeBlocked = false;
    clock.pass(const Duration(days: 1));
    device = Device(root, clock, private: private);
    await device.start();
    expect(device.desk.error, isNull);
    expect(device.log.single.action, 'Completed');
    expect(device.log.single.at, at);
    expect(private.listSync(), isEmpty);
  });

  test(
    'what the Android widget did is logged when the app next runs',
    () async {
      final private = Directory.systemTemp.createTempSync('weekend');
      addTearDown(() => private.deleteSync(recursive: true));
      await Device(root, clock, private: private).desk.attach(root);
      var device = Device(root, clock, private: private);
      await device.start();
      await device.desk.open(sources);
      final before = root.files[tasksPath]!;
      final after = before.replaceFirst('[] Report', '[x] Report');
      root.files[tasksPath] = after;
      // As WeekendOutbox.kt writes it.
      File('${private.path}/01798106890123000-0a1b2c3d.json').writeAsStringSync(
        jsonEncode({
          'folder': 'memory',
          'app': 'PlainTasks',
          'path': tasksPath,
          'atUtc': '2026-12-24T10:08:10.123000Z',
          'before': before,
          'after': after,
          'hint': {'sameOrder': true, 'edited': null, 'removed': <int>[]},
          'undo': false,
        }),
      );
      clock.pass(const Duration(days: 2));
      device = Device(root, clock, private: private);
      await device.start();
      expect(device.log.single.action, 'Completed');
      expect(device.log.single.atUtc, '2026-12-24T10:08:10.123000Z');
      final state = jsonDecode(root.files['Weekend Update/state.json']!) as Map;
      expect(state['gaps'], isEmpty);
    },
  );

  test('comes out on Monday, once, and never changes', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    expect(device.desk.issues, isEmpty);
    // The first week is partial, so nothing here is counted in it.
    clock.instant = DateTime.utc(2026, 12, 28, 9);
    final tasks = await device.tasks();
    for (var i = 0; i < 5; i++) {
      clock.pass(const Duration(hours: 1));
      await move(tasks, 'Report', i.isEven ? 'Home' : 'Work');
    }
    await device.settle();
    expect(device.desk.issues.single.key, '2026-12-21');
    expect(device.desk.issues.single.coveredFrom, DateTime.utc(2026, 12, 23));
    clock.instant = DateTime.utc(2027, 1, 3, 23, 59, 59);
    await device.settle();
    expect(device.desk.issues, hasLength(1));
    clock.instant = DateTime.utc(2027, 1, 4);
    await device.settle();
    expect(device.desk.error, isNull);
    final issue = device.desk.issues.first;
    expect(issue.key, '2026-12-28');
    expect(issue.stories.single.rule, 'task_moves');
    expect(issue.stories.single.text, contains('“Report”'));

    const path = 'Weekend Update/Issues/2026-12-28.json';
    final original = root.files[path];
    clock.pass(const Duration(days: 1));
    await rename(tasks, 'Report', 'Something else');
    await tasks.toggle(find(tasks, 'Something else'));
    await device.settle();
    final again = Device(root, clock);
    await again.start();
    await again.settle();
    expect(root.files[path], original);
    expect(again.desk.issues.first.encode(), original);
    expect(device.desk.issues, hasLength(2));
  });

  test('missed weeks are caught up without inventing a past', () async {
    var device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    // Every open task gets five stars by hand, at a time nobody knows.
    root.files[tasksPath] =
        'Home\n\n${[for (var i = 0; i < 9; i++) '[] Chore $i; *****\n'].join()}';
    clock.instant = DateTime.utc(2027, 1, 20);
    device = Device(root, clock);
    await device.start();
    await device.settle();
    expect(device.desk.error, isNull);
    expect(
      [for (final issue in device.desk.issues) issue.key],
      ['2027-01-11', '2027-01-04', '2026-12-28', '2026-12-21'],
    );
    for (final issue in device.desk.issues) {
      expect(issue.stories.single.rule, 'quiet');
      expect(issue.observed, isFalse);
    }
    clock.instant = DateTime.utc(2027, 2, 1);
    await device.settle();
    // News in the week whose end it is known for, and old news after that.
    expect(
      [for (final i in device.desk.issues.take(2)) i.stories.single.rule],
      ['quiet', 'task_stars'],
    );
  });

  test('waits for a file that is not there', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    clock.instant = DateTime.utc(2026, 12, 29);
    final media = root.files.remove(mediaPath)!;
    await device.settle();
    expect(device.desk.issues, isEmpty);
    expect(device.desk.error, contains(mediaPath));
    root.files[mediaPath] = media;
    await device.settle();
    expect(device.desk.error, isNull);
    expect(device.desk.issues, hasLength(1));
  });

  test('two devices that published apart settle on one issue', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    clock.instant = DateTime.utc(2026, 12, 28);
    await device.settle();
    const path = 'Weekend Update/Issues/2026-12-21.json';
    final mine = Issue.decode(root.files[path]!);
    final earlier = Issue(
      monday: mine.monday,
      zone: mine.zone,
      publishedAt: mine.publishedAt.subtract(const Duration(minutes: 1)),
      stories: mine.stories,
      observed: false,
    );
    root.files['Weekend Update/Issues/2026-12-21.sync-conflict-1-2-B.json'] =
        earlier.encode();
    await device.settle();
    expect(root.files[path], earlier.encode());
    expect(root.files.keys.where((k) => k.contains('conflict')), isEmpty);
    expect(device.desk.issues.single.publishedAt, earlier.publishedAt);
  });

  test('an issue that cannot be read is neither lost nor replaced', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    root.files['Weekend Update/Issues/2026-12-21.json'] = '{';
    clock.instant = DateTime.utc(2026, 12, 28);
    await device.settle();
    expect(root.files['Weekend Update/Issues/2026-12-21.json'], '{');
    expect(device.desk.unreadable, ['2026-12-21']);
  });

  test('two devices taking turns add up to one history', () async {
    final a = Device(root, clock), b = Device(root, clock);
    await a.start();
    await a.desk.open(sources);
    await b.start();
    expect(b.desk.enabled, isTrue);
    for (var i = 0; i < 4; i++) {
      clock.pass(const Duration(hours: 1));
      final device = i.isEven ? a : b;
      final tasks = await device.tasks();
      await move(tasks, 'Report', i.isEven ? 'Home' : 'Work');
      await device.settle();
    }
    expect(a.actions, List.filled(4, 'Moved'));
    expect({for (final e in a.log) e.id}, hasLength(1));
    final state = jsonDecode(root.files['Weekend Update/state.json']!) as Map;
    expect(state['gaps'], isEmpty);
  });

  test('the tools the app opens are connected to the log', () async {
    final workspace = AppWorkspace();
    addTearDown(workspace.weekend.dispose);
    await workspace.use(root);
    await workspace.weekend.open(workspace.weekendSources);
    final tasks = await workspace.openTasks(tasksPath);
    addTearDown(tasks.dispose);
    final media = await workspace.openMedia(mediaPath);
    addTearDown(media.dispose);
    await tasks.toggle(tasks.document.tasks.first);
    await media.removeEntry('4');
    await workspace.weekend.attach(root);
    final log = [
      for (final entry in root.files.entries)
        if (entry.key.contains('/Events/')) ...decodeEvents(entry.value),
    ];
    expect(
      [for (final e in log) '${e.app} ${e.action}'],
      ['PlainTasks Completed', 'MochaList Deleted'],
    );
  });

  test('its own files are never taken for a tool\'s', () async {
    final device = Device(root, clock);
    await device.start();
    await device.desk.open(sources);
    final workspace = AppWorkspace();
    await workspace.use(root);
    expect(workspace.candidates[PersonalApp.media], [mediaPath]);
    expect(workspace.candidates[PersonalApp.tasks], [tasksPath]);
    expect(workspace.legacyEventPaths, isEmpty);
    addTearDown(workspace.weekend.dispose);
  });
}
