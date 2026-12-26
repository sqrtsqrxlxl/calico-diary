import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'portable.dart';
import 'storage.dart';
import 'model.dart';
import 'apps/plain_tasks/storage.dart' as tasks;
import 'apps/plain_tasks/controller.dart';
import 'apps/media_log/controller.dart';
import 'apps/daymark/controller.dart';
import 'apps/tally/controller.dart';
import 'apps/meigen/controller.dart';
import 'document_controller.dart';
import 'l10n/l10n.dart';
import 'weekend/desk.dart';
import 'weekend/events.dart' show mochaList, plainTasks;
import 'weekend/outbox.dart';

enum PersonalApp { kronoblok, tasks, media, daymark, tally, meigen }

class AppWorkspace extends ChangeNotifier {
  AppWorkspace({this.settingsFile, this.support, this.directory});
  final File? settingsFile;
  final Directory? support;

  /// The weekly newspaper, and the log it is written from.
  late final WeekendDesk weekend = WeekendDesk(
    outbox: Outbox(
      support == null ? null : Directory('${support!.path}/weekend'),
    ),
  );
  DataDirectory? directory;
  List<DataEntry> entries = [];
  final Map<PersonalApp, List<String>> candidates = {
    for (final app in PersonalApp.values) app: [],
  };
  final Map<PersonalApp, String> bindings = {};
  final List<String> legacyEventPaths = [];

  static Future<AppWorkspace> restore() async {
    final support = await appSupportDirectory();
    final workspace = AppWorkspace(
      settingsFile: File('${support.path}/workspace.json'),
      support: support,
    );
    if (await workspace.settingsFile!.exists()) {
      final config =
          jsonDecode(await workspace.settingsFile!.readAsString()) as Map;
      final folder = await DataDirectory.open(config['folder'] as String);
      await workspace.use(folder, persist: false);
      for (final app in PersonalApp.values) {
        final path = (config['files'] as Map?)?[app.name];
        if (path is String) {
          validateDataPath(path);
          workspace.bindings[app] = path;
        }
      }
      workspace._syncWidget();
    } else {
      final old = File('${support.path}/settings.json');
      if (await old.exists()) {
        final config = jsonDecode(await old.readAsString()) as Map;
        if (config['sharedPath'] is String) {
          await workspace.use(
            await DataDirectory.open(config['sharedPath'] as String),
          );
        }
      }
    }
    return workspace;
  }

  Future<void> use(DataDirectory next, {bool persist = true}) async {
    final found = <DataEntry>[];
    final matches = {for (final app in PersonalApp.values) app: <String>[]};
    // The JSON files of the apps that name themselves in them.
    const named = {
      'media_log': PersonalApp.media,
      'kronoblok': PersonalApp.kronoblok,
      'daymark': PersonalApp.daymark,
      'tally': PersonalApp.tally,
    };
    // Where a file that cannot be read is still known by its name, so that it
    // is reported rather than replaced.
    const usual = {
      'media-log.json': PersonalApp.media,
      'mochalist.json': PersonalApp.media,
      'kronoblok.json': PersonalApp.kronoblok,
      'daymark.json': PersonalApp.daymark,
      'tally.json': PersonalApp.tally,
    };
    final legacy = <String>[];
    // Null for a missing file, and for one that is not UTF-8 text, such as an
    // old note. That must not keep the rest of the folder from opening.
    Future<(String?, {bool foreign})> peek(String path) async {
      try {
        return (await next.read(path), foreign: false);
      } on FormatException {
        return (null, foreign: true);
      }
    }

    Future<void> scan(String path, int depth, {bool inspect = true}) async {
      final children = await next.list(path);
      for (final entry in children) {
        found.add(entry);
        if (!inspect && !entry.isDirectory) continue;
        if (entry.isDirectory) {
          if (entry.name == 'events') {
            final oldFiles = await next.list(entry.path);
            found.addAll(oldFiles);
            // An emptied events folder is left over too: tidy it as well.
            if (oldFiles.isEmpty ||
                oldFiles.any(
                  (file) =>
                      !file.isDirectory &&
                      RegExp(r'^evt-[a-f0-9]{32}\.json$').hasMatch(file.name),
                )) {
              legacy.add(entry.path);
            }
            continue;
          }
          if (depth < 4 &&
              !{'build', 'node_modules', 'dist', '.git'}.contains(entry.name)) {
            // Monthly history never holds an app's main file: show it in the
            // browser, but do not read years of months on every scan. The same
            // goes for the newspaper's own files.
            await scan(
              entry.path,
              depth + 1,
              inspect:
                  inspect &&
                  !entry.name.endsWith('.months') &&
                  entry.path != weekendFolder,
            );
          }
        } else if (entry.path.toLowerCase().endsWith('.json') &&
            !entry.name.contains('sync-conflict')) {
          final (source, :foreign) = await peek(entry.path);
          if (source == null && !foreign) continue;
          try {
            if (source == null) throw const FormatException();
            final value = jsonDecode(
              source.startsWith('\uFEFF') ? source.substring(1) : source,
            );
            if (value is Map && named[value['app']] != null) {
              matches[named[value['app']]]!.add(entry.path);
            }
          } catch (_) {
            if (usual[entry.name.toLowerCase()] case final app?) {
              matches[app]!.add(entry.path);
            }
          }
        } else if (entry.name.toLowerCase() == 'meigen.md') {
          matches[PersonalApp.meigen]!.add(entry.path);
        } else if (entry.path.toLowerCase().endsWith('.txt') &&
            !entry.name.contains('sync-conflict')) {
          final (source, :foreign) = await peek(entry.path);
          final name = entry.name.toLowerCase();
          if (source != null || foreign) {
            final known = name == 'tasks.txt' || name.contains('todo');
            if (!known &&
                !(source?.contains(RegExp('<Todo-List>|===Tasks===')) ??
                    false)) {
              continue;
            }
            matches[PersonalApp.tasks]!.add(entry.path);
          }
        }
      }
    }

    await scan('', 0);
    if (persist && settingsFile != null) {
      await saveDeviceSettings(settingsFile!, {
        'folder': next.location,
        'files': <String, String>{},
      });
    }
    if (!identical(next, weekend.directory)) unawaited(weekend.attach(next));
    directory = next;
    entries = found;
    bindings.clear();
    legacyEventPaths
      ..clear()
      ..addAll(legacy);
    for (final app in PersonalApp.values) {
      candidates[app] = matches[app]!;
    }
    _syncWidget();
    notifyListeners();
  }

  /// The file an app opens: the remembered one, or the only one found.
  String? fileOf(PersonalApp app) =>
      bindings[app] ??
      (candidates[app]!.length == 1 ? candidates[app]!.single : null);

  /// The files the newspaper is written from.
  Sources get weekendSources => Sources(
    kronoblok: fileOf(PersonalApp.kronoblok),
    tasks: fileOf(PersonalApp.tasks),
    media: fileOf(PersonalApp.media),
    daymark: fileOf(PersonalApp.daymark),
    tally: fileOf(PersonalApp.tally),
    meigen: fileOf(PersonalApp.meigen),
  );

  /// The widget shows the files the apps open.
  void _syncWidget() {
    unawaited(
      configureHomeWidget(
        folder: directory?.location,
        tasks: fileOf(PersonalApp.tasks),
        media: fileOf(PersonalApp.media),
        daymark: fileOf(PersonalApp.daymark),
        meigen: fileOf(PersonalApp.meigen),
      ),
    );
  }

  Future<void> rescan() async {
    if (directory == null) return;
    final previous = Map<PersonalApp, String>.from(bindings);
    await use(directory!, persist: false);
    bindings.addAll(previous);
    _syncWidget();
  }

  String defaultPath(PersonalApp app) {
    if (app == PersonalApp.kronoblok && legacyEventPaths.length == 1) {
      final parent = legacyEventPaths.single.split('/')..removeLast();
      return [...parent, 'kronoblok.json'].join('/');
    }
    return switch (app) {
      PersonalApp.kronoblok => 'Kronoblok/kronoblok.json',
      PersonalApp.tasks => 'Plain Tasks/tasks.txt',
      PersonalApp.media => 'MochaList/mochalist.json',
      PersonalApp.daymark => 'Daymark/daymark.json',
      PersonalApp.tally => 'Tally/tally.json',
      PersonalApp.meigen => 'Meigen/meigen.md',
    };
  }

  Future<void> remember(PersonalApp app, String path) async {
    final next = Map<PersonalApp, String>.from(bindings)..[app] = path;
    if (settingsFile != null) {
      await saveDeviceSettings(settingsFile!, {
        'folder': directory!.location,
        'files': {
          for (final entry in next.entries) entry.key.name: entry.value,
        },
      });
    }
    bindings[app] = path;
    await rescan();
    _syncWidget();
  }

  Future<Journal> openJournal(String path) async {
    final file = DataFile(directory!, path);
    final exists = await file.read();
    JournalState? migration;
    final events = <String, JournalEvent>{};
    final folders = <_LegacyFolder>[];
    Future<void> collect(DataDirectory root, String eventsPath) async {
      final folder = _LegacyFolder(root, eventsPath);
      folders.add(folder);
      for (final entry in await root.list(eventsPath)) {
        if (entry.isDirectory ||
            !RegExp(r'^evt-[a-f0-9]{32}\.json$').hasMatch(entry.name)) {
          continue;
        }
        final source = await root.read(entry.path);
        if (source != null) {
          final event = JournalEvent.decode(source, entry.name);
          if (events[event.id] case final previous?) {
            if (previous.encode() != event.encode()) {
              throw FormatException(
                tr.sharedLegacyFilesConflictAllOriginalsAre,
              );
            }
          }
          events[event.id] = event;
          folder.events.add(event);
          folder.files.add(entry.path);
        }
      }
    }

    final hasLegacyAppFolder =
        support != null &&
        await Directory('${support!.path}/data/events').exists();
    if (hasLegacyAppFolder) {
      await collect(DiskDirectory('${support!.path}/data'), 'events');
    }
    for (final legacy in legacyEventPaths) {
      await collect(directory!, legacy);
    }
    final importing =
        exists == null && !bindings.containsKey(PersonalApp.kronoblok);
    if (importing && events.isNotEmpty) migration = JournalState(events.values);
    final journal = Journal(file: file);
    try {
      await journal.initialize(
        createIfMissing: !bindings.containsKey(PersonalApp.kronoblok),
        initial: migration,
      );
      // Each old event folder is removed once the journal holds all of its
      // history, whether it was imported now or on an earlier run.
      for (final folder in folders) {
        await _removeImportedEvents(folder, journal.state);
      }
      await remember(PersonalApp.kronoblok, path);
      return journal;
    } catch (_) {
      journal.dispose();
      rethrow;
    }
  }

  /// Deletes a Kronoblok 1.0.0 events folder's files once their history is
  /// in the journal. Only the event files read are touched, and only when the
  /// saved journal holds every tag and slot they describe. Anything else in
  /// the folder stays, and so does a folder that is not then empty. Cleanup
  /// is best effort: a failure leaves files behind, never data lost.
  static Future<void> _removeImportedEvents(
    _LegacyFolder folder,
    JournalState saved,
  ) async {
    final history = JournalState(folder.events);
    final complete =
        history.slots.entries.every(
          (entry) => saved.slots[entry.key] == entry.value,
        ) &&
        history.tags.keys.every(saved.tags.containsKey);
    if (!complete) return;
    for (final path in folder.files) {
      try {
        await folder.root.remove(path);
      } catch (_) {}
    }
    try {
      if ((await folder.root.list(folder.path)).isEmpty) {
        await folder.root.remove(folder.path);
      }
    } catch (_) {}
  }

  Future<MediaController> openMedia(String path) async {
    final controller = MediaController(DataFile(directory!, path));
    try {
      await controller.initialize(
        createIfMissing: !bindings.containsKey(PersonalApp.media),
      );
      controller.onSaved = (before, after, undo) => unawaited(
        weekend.record(
          app: mochaList,
          path: path,
          before: before,
          after: after,
          undo: undo,
        ),
      );
      await remember(PersonalApp.media, path);
      return controller;
    } catch (_) {
      controller.dispose();
      rethrow;
    }
  }

  /// Opens the file of one of the apps built on [DocumentController].
  Future<C> _openDocument<C extends DocumentController<Object?>>(
    PersonalApp app,
    String path,
    C Function(DataFile file) create,
  ) async {
    final controller = create(DataFile(directory!, path));
    try {
      await controller.initialize(createIfMissing: !bindings.containsKey(app));
      await remember(app, path);
      return controller;
    } catch (_) {
      controller.dispose();
      rethrow;
    }
  }

  Future<DaymarkController> openDaymark(String path) =>
      _openDocument(PersonalApp.daymark, path, DaymarkController.new);
  Future<TallyController> openTally(String path) =>
      _openDocument(PersonalApp.tally, path, TallyController.new);
  Future<MeigenController> openMeigen(String path) => _openDocument(
    PersonalApp.meigen,
    path,
    (file) => MeigenController(
      file,
      aheadFile: settingsFile == null
          ? null
          : File('${settingsFile!.parent.path}/meigen-clock.json'),
    ),
  );

  Future<TodoController> openTasks(String path) async {
    final file = DataFile(directory!, path);
    final existing = await file.read();
    if (existing == null) {
      if (bindings.containsKey(PersonalApp.tasks)) {
        throw FileSystemException(tr.sharedYourTasksFileIsMissing);
      }
      var initial = await rootBundle.loadString(
        'assets/plain_tasks/scratchpad.txt',
      );
      if (Platform.isWindows) {
        final previousSettings = File(
          '${Platform.environment['APPDATA']}/Plain Tasks/settings.json',
        );
        try {
          if (await previousSettings.exists()) {
            final config =
                jsonDecode(await previousSettings.readAsString()) as Map;
            final source = File(config['location'] as String);
            if (await source.exists()) initial = await source.readAsString();
          }
        } catch (_) {
          // Old settings that cannot be read are no reason not to start.
        }
      }
      await file.write(initial, expected: null);
    }
    final controller = TodoController();
    await controller.connect(WorkspaceTextStore(file), remember: false);
    if (controller.error != null) {
      final message = controller.error!;
      controller.dispose();
      throw StateError(message);
    }
    controller.onSaved = (before, after, hint, undo) => unawaited(
      weekend.record(
        app: plainTasks,
        path: path,
        before: before,
        after: after,
        hint: hint,
        undo: undo,
      ),
    );
    await remember(PersonalApp.tasks, path);
    return controller;
  }
}

/// A Kronoblok 1.0.0 `events` folder and what was read from it.
class _LegacyFolder {
  _LegacyFolder(this.root, this.path);
  final DataDirectory root;
  final String path;
  final List<JournalEvent> events = [];
  final List<String> files = [];
}

class WorkspaceTextStore implements tasks.TextStore {
  WorkspaceTextStore(this.file);
  final DataFile file;
  @override
  String get name => file.path.split('/').last;
  @override
  String get location => file.displayPath;
  @override
  Future<String> read() async {
    final value = await file.read();
    if (value == null) {
      throw FileSystemException(tr.sharedYourTasksFileIsMissing);
    }
    return value;
  }

  @override
  Future<void> write(String expected, String next) async {
    try {
      await file.write(next, expected: expected);
    } on DataChanged {
      throw const tasks.FileChanged();
    }
  }
}
