import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../apps/daymark/model.dart';
import '../apps/media_log/model.dart';
import '../apps/meigen/model.dart';
import '../apps/plain_tasks/document.dart';
import '../apps/tally/model.dart';
import '../calendar.dart';
import '../model.dart' show ActivityTag, newId;
import '../portable.dart';
import '../storage.dart' show Journal;
import 'edition.dart';
import 'events.dart';
import 'identity.dart';
import 'issue.dart';
import 'outbox.dart';
import 'pack.dart';
import 'rules.dart';
import 'scoring.dart';
import 'zone.dart';

const weekendFolder = 'Weekend Update';
const _settingsPath = '$weekendFolder/weekend-update.json';
const _statePath = '$weekendFolder/state.json';
const _eventsFolder = '$weekendFolder/Events';
const _issuesFolder = '$weekendFolder/Issues';

/// Where each tool's file is, for the tools in use. The last two names are
/// those of the log's own apps.
class Sources {
  const Sources({
    this.tasks,
    this.media,
    this.kronoblok,
    this.daymark,
    this.tally,
    this.meigen,
  });
  final String? tasks, media, kronoblok, daymark, tally, meigen;
}

class WeekendSettings {
  const WeekendSettings({
    required this.startedAt,
    required this.zone,
    this.sleep,
    this.quotes = true,
  });

  /// When the newspaper was first opened. Nothing before it is on record.
  final DateTime startedAt;
  final String zone;

  /// The tag that means sleep. Null is the one calico came with, if it is
  /// there; empty is none.
  final String? sleep;

  /// Whether lines from Meigen may be printed.
  final bool quotes;

  String? sleepIn(Map<String, ActivityTag> tags) {
    final id = sleep ?? 'sleep';
    return tags.containsKey(id) ? id : null;
  }

  String encode() =>
      '${const JsonEncoder.withIndent('  ').convert({'schema': 1, 'app': 'weekend_update', 'startedAtUtc': fullStamp(startedAt), 'zone': zone, if (sleep != null) 'sleep': sleep, 'quotes': quotes})}\n';

  factory WeekendSettings.decode(String source) {
    try {
      final value = jsonDecode(source) as Map;
      if (value['schema'] != 1 || value['app'] != 'weekend_update') {
        throw const FormatException();
      }
      return WeekendSettings(
        startedAt: DateTime.parse(value['startedAtUtc'] as String),
        zone: ReportingZone(value['zone'] as String).name,
        sleep: value['sleep'] as String?,
        quotes: value['quotes'] as bool,
      );
    } catch (_) {
      throw const FormatException(
        'The Weekend Update settings cannot be read.',
      );
    }
  }
}

/// A tool's records as the log last knew them.
class _Known {
  _Known(this.path, this.checkedAt, this.tasks, this.media);
  final String path;

  /// The last moment these were certainly what the file held.
  final DateTime checkedAt;
  final List<TaskRecord> tasks;
  final List<MediaRecord> media;

  Map<String, Object?> toJson() => {
    'path': path,
    'checkedAtUtc': fullStamp(checkedAt),
    if (tasks.isNotEmpty) 'tasks': tasks,
    if (media.isNotEmpty) 'media': media,
  };
  factory _Known.fromJson(Map<String, dynamic> value) => _Known(
    value['path'] as String,
    DateTime.parse(value['checkedAtUtc'] as String),
    [
      for (final row in value['tasks'] as List? ?? [])
        TaskRecord.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
    [
      for (final row in value['media'] as List? ?? [])
        MediaRecord.fromJson(Map<String, dynamic>.from(row as Map)),
    ],
  );
}

/// Which task is which, and what is not known about the past.
class _State {
  _State(this.known, this.gaps, this.applied);
  final Map<String, _Known> known;
  final List<Gap> gaps;
  final List<String> applied;

  String encode() =>
      '${const JsonEncoder.withIndent(' ').convert({'schema': 1, 'app': 'weekend_update_state', 'applied': applied.length > 50 ? applied.sublist(applied.length - 50) : applied, 'gaps': gaps, 'known': known})}\n';

  factory _State.decode(String source) {
    try {
      final value = jsonDecode(source) as Map;
      if (value['schema'] != 1 || value['app'] != 'weekend_update_state') {
        throw const FormatException();
      }
      return _State(
        {
          for (final entry in (value['known'] as Map).entries)
            entry.key as String: _Known.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            ),
        },
        [
          for (final gap in value['gaps'] as List)
            Gap.fromJson(Map<String, dynamic>.from(gap as Map)),
        ],
        [for (final id in value['applied'] as List) id as String],
      );
    } catch (_) {
      throw const FormatException('The Weekend Update records cannot be read.');
    }
  }
}

/// Keeps the log of what changes in Plain Tasks and MochaList, and writes the
/// newspaper from it and the other tools' own files once a week is over.
///
/// Until the newspaper is first opened it does nothing at all. After that
/// nothing it does can hold up or fail an edit in a tool.
class WeekendDesk extends ChangeNotifier {
  WeekendDesk({
    Outbox? outbox,
    this.clock = const LocalClock(),
    this.trace,
    Future<String> Function()? loadPack,
  }) : outbox = outbox ?? Outbox(),
       _loadPack =
           loadPack ??
           (() => rootBundle.loadString(
             'assets/weekend/weekend-update.en-GB.json',
           ));
  final Outbox outbox;
  final LocalClock clock;
  final Trace? trace;
  final Future<String> Function() _loadPack;

  DataDirectory? directory;
  WeekendSettings? settings;

  /// Newest first.
  List<Issue> issues = const [];

  /// Weeks whose issue is there but cannot be read.
  List<String> unreadable = const [];
  String? error;
  CopyPack? _pack;
  bool _closed = false;
  Timer? _timer;
  Future<void> _queue = Future.value();

  /// The last change logged for each app, for taking it back whole.
  final Map<String, (Dispatch, _Known, List<WeekendEvent>)> _last = {};

  bool get enabled => settings != null;
  ReportingZone get zone => ReportingZone(settings!.zone);
  Week get thisWeek => Week.of(clock.now(), zone);

  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    super.dispose();
  }

  /// Runs [action] in turn. What goes wrong is kept for the newspaper's page
  /// and tried again another time.
  Future<void> _quietly(Future<void> Function(DataDirectory root) action) =>
      _serial(() async {
        final root = directory;
        if (root == null) return;
        try {
          await action(root);
          if (identical(root, directory)) error = null;
        } catch (e) {
          if (identical(root, directory)) error = describeError(e);
        }
        _notify();
      });

  /// Turns to another data folder, or the same one read anew.
  Future<void> attach(DataDirectory? next) {
    if (!identical(next, directory)) {
      settings = null;
      issues = const [];
      unreadable = const [];
      error = null;
      _last.clear();
      _timer?.cancel();
    }
    directory = next;
    return _quietly((root) async {
      await _loadSettings(root);
      await configureWeekendWidget(enabled: enabled);
      if (enabled) await _drain(root);
    });
  }

  // Files

  /// The files in one of this feature's folders, or none if it is not there.
  Future<List<DataEntry>> _files(DataDirectory root, String folder) async {
    final parts = folder.split('/');
    var path = '';
    for (final part in parts) {
      final entries = await root.list(path);
      final next = path.isEmpty ? part : '$path/$part';
      if (!entries.any((e) => e.isDirectory && e.path == next)) return const [];
      path = next;
    }
    return [
      for (final entry in await root.list(folder))
        if (!entry.isDirectory) entry,
    ];
  }

  static bool _isCopy(String name, String stem) =>
      name.startsWith('$stem.sync-conflict-') && name.endsWith('.json');

  static Future<void> _discard(
    DataDirectory root,
    Iterable<String> copies,
  ) async {
    for (final copy in copies) {
      try {
        await root.remove(copy);
      } catch (_) {
        // Bringing it in again next time changes nothing.
      }
    }
  }

  Future<void> _loadSettings(DataDirectory root) async {
    final source = await root.read(_settingsPath);
    if (source == null) {
      settings = null;
      return;
    }
    var chosen = WeekendSettings.decode(source);
    final copies = <String>[];
    for (final file in await _files(root, weekendFolder)) {
      if (!_isCopy(file.name, 'weekend-update')) continue;
      final other = await root.read(file.path);
      if (other == null) continue;
      final theirs = WeekendSettings.decode(other);
      copies.add(file.path);
      // Two devices opened it for the first time while apart, or one changed
      // a setting: coverage began with the first.
      if (theirs.startedAt.isBefore(chosen.startedAt)) {
        chosen = WeekendSettings(
          startedAt: theirs.startedAt,
          zone: theirs.zone,
          sleep: chosen.sleep ?? theirs.sleep,
          quotes: chosen.quotes && theirs.quotes,
        );
      }
    }
    if (copies.isNotEmpty) {
      if (chosen.encode() != source) {
        await root.write(_settingsPath, chosen.encode(), expected: source);
      }
      await _discard(root, copies);
    }
    settings = chosen;
  }

  Future<(String?, _State, List<String>)> _loadState(DataDirectory root) async {
    final source = await root.read(_statePath);
    final state = source == null ? _State({}, [], []) : _State.decode(source);
    final copies = <String>[];
    for (final file in await _files(root, weekendFolder)) {
      if (!_isCopy(file.name, 'state')) continue;
      final other = await root.read(file.path);
      if (other == null) continue;
      final theirs = _State.decode(other);
      copies.add(file.path);
      final seen = {for (final gap in state.gaps) jsonEncode(gap)};
      state.gaps.addAll(theirs.gaps.where((gap) => seen.add(jsonEncode(gap))));
      state.applied.insertAll(
        0,
        theirs.applied.where((id) => !state.applied.contains(id)),
      );
      for (final entry in theirs.known.entries) {
        state.known.putIfAbsent(entry.key, () => entry.value);
      }
    }
    return (source, state, copies);
  }

  Future<void> _saveState(
    DataDirectory root,
    (String?, _State, List<String>) loaded,
  ) async {
    final (source, state, copies) = loaded;
    await root.write(_statePath, state.encode(), expected: source);
    await _discard(root, copies);
  }

  /// One month of the log with every copy of it brought together.
  Future<(String?, List<WeekendEvent>, List<String>)> _loadMonth(
    DataDirectory root,
    String month,
    List<DataEntry> files,
  ) async {
    final path = '$_eventsFolder/$month.json';
    final source = await root.read(path);
    final copies = [
      for (final file in files)
        if (_isCopy(file.name, month)) file.path,
    ];
    final replicas = <List<WeekendEvent>>[
      if (source != null) decodeEvents(source),
    ];
    for (final copy in copies) {
      if (await root.read(copy) case final other?) {
        replicas.add(decodeEvents(other));
      }
    }
    return (source, mergeEvents(replicas), copies);
  }

  Future<void> _log(
    DataDirectory root,
    List<WeekendEvent> events, {
    bool takeBack = false,
  }) async {
    final months = <String, List<WeekendEvent>>{};
    for (final event in events) {
      (months[shardOf(event.at)] ??= []).add(event);
    }
    if (months.isEmpty) return;
    final files = await _files(root, _eventsFolder);
    for (final MapEntry(key: month, value: changes) in months.entries) {
      final (source, there, copies) = await _loadMonth(root, month, files);
      final List<WeekendEvent> next;
      if (takeBack) {
        next = [...there];
        for (final event in changes) {
          final i = next.indexWhere((e) => e.tuple == event.tuple);
          if (i >= 0) next.removeAt(i);
        }
      } else {
        // Joined rather than added, so doing it twice is doing it once.
        next = mergeEvents([there, changes]);
      }
      final encoded = encodeEvents(next);
      if (encoded != source) {
        await root.write(
          '$_eventsFolder/$month.json',
          encoded,
          expected: source,
        );
      }
      await _discard(root, copies);
    }
  }

  Future<List<WeekendEvent>> _history(DataDirectory root) async {
    final files = await _files(root, _eventsFolder);
    final months = {
      for (final file in files)
        if (RegExp(r'^(\d{4}-\d\d)\.').firstMatch(file.name) case final match?)
          match[1]!,
    };
    return [
      for (final month in months) ...(await _loadMonth(root, month, files)).$2,
    ];
  }

  // Recording

  /// Notes a change that has just been saved to a tool's file.
  Future<void> record({
    required String app,
    required String path,
    required String before,
    required String after,
    TaskHint hint = const TaskHint(),
    bool undo = false,
  }) async {
    final at = clock.now().toUtc();
    await _quietly((root) async {
      if (!enabled || before == after) return;
      final micros = '${at.microsecondsSinceEpoch}'.padLeft(17, '0');
      await outbox.add(
        Dispatch(
          id: '$micros-${newId().substring(0, 8)}',
          folder: root.location,
          app: app,
          path: path,
          at: at,
          before: before,
          after: after,
          hint: hint,
          undo: undo,
        ),
      );
      await _drain(root);
    });
  }

  Future<void> _drain(DataDirectory root) async {
    for (final item in await outbox.waiting(root.location)) {
      await _enter(root, item);
      await outbox.remove(item);
    }
  }

  Future<void> _enter(DataDirectory root, Dispatch item) async {
    // From before the newspaper was opened.
    if (item.at.isBefore(settings!.startedAt)) return;
    final loaded = await _loadState(root), state = loaded.$2;
    if (state.applied.contains(item.id)) return;
    final last = _last.remove(item.app);
    if (item.undo &&
        last != null &&
        last.$1.path == item.path &&
        last.$1.after == item.before &&
        last.$1.before == item.after) {
      await _log(root, last.$3, takeBack: true);
      state.known[item.app] = _Known(
        item.path,
        item.at,
        last.$2.tasks,
        last.$2.media,
      );
      state.applied.add(item.id);
      await _saveState(root, loaded);
      return;
    }
    final before = _observe(state, item.app, item.path, item.before, item.at);
    final _Known after;
    final List<WeekendEvent> events;
    if (item.app == plainTasks) {
      final records = taskRecords(TodoDocument.parse(item.after));
      final match = matchTasks(before.tasks, records, item.hint);
      final now = _named(
        records,
        [for (final i in match) i == null ? null : before.tasks[i].id],
        before.tasks,
        fullStamp(item.at),
      );
      after = _Known(item.path, item.at, now, const []);
      events = taskEvents(before.tasks, now, item.at);
    } else {
      final now = _titles(item.after);
      after = _Known(item.path, item.at, const [], now);
      events = mediaEvents(before.media, now, item.at);
    }
    await _log(root, events);
    state.known[item.app] = after;
    state.applied.add(item.id);
    await _saveState(root, loaded);
    _last[item.app] = (item, before, events);
  }

  static List<MediaRecord> _titles(String source) => [
    for (final entry in MediaDocument.decode(source).entries)
      MediaRecord.of(entry),
  ];

  /// Gives an ID to every task that has none yet. The same tasks found on
  /// another device get the same ones.
  static List<TaskRecord> _named(
    List<TaskRecord> records,
    List<String?> ids,
    List<TaskRecord> earlier,
    String origin,
  ) {
    final used = {for (final task in earlier) task.id, ...ids.nonNulls};
    return [
      for (final (i, task) in records.indexed)
        task.withId(
          ids[i] ??
              () {
                for (var n = 0; ; n++) {
                  final id = nameId(
                    '$origin\u0000${task.label}\u0000${task.title}\u0000$n',
                  );
                  if (used.add(id)) return id;
                }
              }(),
        ),
    ];
  }

  /// What [source] holds at [at], matched to what was known before. Whatever
  /// changed in between did so at a time nobody wrote down, which leaves a gap
  /// in the log rather than events.
  _Known _observe(
    _State state,
    String app,
    String path,
    String source,
    DateTime at,
  ) {
    final was = state.known[app];
    final same = was != null && was.path == path;
    final changed = <String>{};
    final _Known now;
    if (app == plainTasks) {
      final records = taskRecords(TodoDocument.parse(source));
      final earlier = same ? was.tasks : const <TaskRecord>[];
      final match = matchTasks(earlier, records);
      final tasks = _named(
        records,
        [for (final i in match) i == null ? null : earlier[i].id],
        earlier,
        '',
      );
      changed.addAll(taskEvents(earlier, tasks, at).map((e) => e.id));
      now = _Known(path, at, tasks, const []);
    } else {
      final media = _titles(source);
      changed.addAll(
        mediaEvents(same ? was.media : const [], media, at).map((e) => e.id),
      );
      now = _Known(path, at, const [], media);
    }
    if (!same || changed.isNotEmpty) {
      state.gaps.add(
        Gap(app, was?.checkedAt ?? settings!.startedAt, at, {
          if (same) ...changed else '*',
        }),
      );
    }
    state.known[app] = now;
    return now;
  }

  // The newspaper

  /// Opens the newspaper: the first time, this is where its coverage begins.
  /// Then brings out whatever is due.
  Future<void> open(Sources sources) async {
    await _quietly((root) async {
      await _loadSettings(root);
      if (enabled) return;
      final now = clock.now().toUtc();
      final first = WeekendSettings(
        startedAt: now,
        zone: ReportingZone.device(now, _offset).name,
      );
      settings = first;
      try {
        final loaded = await _loadState(root), state = loaded.$2;
        for (final (app, path) in [
          (plainTasks, sources.tasks),
          (mochaList, sources.media),
        ]) {
          final source = path == null ? null : await root.read(path);
          if (source == null) continue;
          // As things stand, with nothing said about how they got there.
          _observe(state, app, path!, source, now);
        }
        state.gaps.clear();
        await _saveState(root, loaded);
        await root.write(_settingsPath, first.encode(), expected: null);
      } catch (_) {
        settings = null;
        rethrow;
      }
      await configureWeekendWidget(enabled: true);
    });
    if (enabled) await publish(sources);
  }

  Duration _offset(DateTime instant) {
    final wall = clock.local(instant), utc = instant.toUtc();
    return DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
    ).difference(
      DateTime.utc(
        utc.year,
        utc.month,
        utc.day,
        utc.hour,
        utc.minute,
        utc.second,
      ),
    );
  }

  Future<void> change(WeekendSettings Function(WeekendSettings) edit) =>
      _serial(() async {
        final root = directory!;
        await _loadSettings(root);
        final next = edit(settings!);
        await root.write(
          _settingsPath,
          next.encode(),
          expected: await root.read(_settingsPath),
        );
        settings = next;
        _notify();
      });

  Future<void> chooseSleep(String tagId) => change(
    (now) => WeekendSettings(
      startedAt: now.startedAt,
      zone: now.zone,
      sleep: tagId,
      quotes: now.quotes,
    ),
  );
  Future<void> allowQuotes(bool allowed) => change(
    (now) => WeekendSettings(
      startedAt: now.startedAt,
      zone: now.zone,
      sleep: now.sleep,
      quotes: allowed,
    ),
  );

  /// Writes the issue of every week that has closed without one. Only looks
  /// at names until there is something to write.
  Future<void> publish(Sources sources) async {
    await _quietly((root) async {
      await _loadSettings(root);
      if (!enabled) return;
      await _drain(root);
      await _loadIssues(root);
      final now = clock.now().toUtc();
      final out = {...issues.map((issue) => issue.key), ...unreadable};
      final due = <Week>[
        for (
          var week = Week.of(settings!.startedAt, zone);
          !week.end.isAfter(now);
          week = week.next
        )
          if (!out.contains(_key(week.monday))) week,
      ];
      if (due.isEmpty) return;
      final facts = await _gather(root, sources, now);
      final pack = _pack ??= CopyPack.decode(await _loadPack());
      for (final week in due) {
        final issue = writeIssue(
          facts(week, Archive(issues).before(week.monday)),
          pack,
          now,
          trace: trace,
        );
        final path = '$_issuesFolder/${issue.key}.json';
        try {
          await root.write(path, issue.encode(), expected: null);
        } on DataChanged {
          // Another device's copy arrived in the meantime. That one stands.
          await _loadIssues(root);
          continue;
        }
        issues = [...issues, issue]
          ..sort((a, b) => b.monday.compareTo(a.monday));
      }
    });
    _schedule(sources);
  }

  /// Stops looking out for the next issue, once nothing is on screen to show
  /// it.
  void rest() => _timer?.cancel();

  static String _key(DateTime monday) =>
      monday.toIso8601String().substring(0, 10);

  /// While the app stays open, brings the next issue out on time.
  void _schedule(Sources sources) {
    _timer?.cancel();
    if (_closed || !enabled) return;
    final wait = thisWeek.end.difference(clock.now().toUtc());
    // Computers sleep and clocks are set, so it looks again every hour.
    _timer = Timer(
      wait > const Duration(hours: 1)
          ? const Duration(hours: 1)
          : wait + const Duration(seconds: 1),
      () => wait > const Duration(hours: 1)
          ? _schedule(sources)
          : unawaited(publish(sources)),
    );
  }

  Future<void> _loadIssues(DataDirectory root) async {
    final found = <String, Issue>{};
    final broken = <String>{};
    final files = await _files(root, _issuesFolder);
    final known = {for (final issue in issues) issue.key: issue};
    final name = RegExp(r'^(\d{4}-\d\d-\d\d)(\.sync-conflict-.*)?\.json$');
    final copies = <String, List<DataEntry>>{};
    for (final file in files) {
      final match = name.firstMatch(file.name);
      if (match == null) continue;
      final key = match[1]!;
      if (match[2] != null) {
        (copies[key] ??= []).add(file);
        continue;
      }
      // Published once and never changed, so read once.
      if (known[key] case final issue?) {
        found[key] = issue;
        continue;
      }
      try {
        final issue = Issue.decode((await root.read(file.path))!);
        if (issue.key != key) throw const FormatException();
        found[key] = issue;
      } on FormatException {
        broken.add(key);
      }
    }
    for (final MapEntry(:key, value: others) in copies.entries) {
      final path = '$_issuesFolder/$key.json';
      final source = await root.read(path);
      var best = found[key];
      final read = <String>[];
      for (final file in others) {
        try {
          final issue = Issue.decode((await root.read(file.path))!);
          if (issue.key != key) continue;
          best = best == null ? issue : Issue.first(best, issue);
          read.add(file.path);
        } on FormatException {
          // Left where it is.
        }
      }
      if (best == null) continue;
      if (best.encode() != source) {
        await root.write(path, best.encode(), expected: source);
      }
      await _discard(root, read);
      found[key] = best;
      broken.remove(key);
    }
    issues = found.values.toList()
      ..sort((a, b) => b.monday.compareTo(a.monday));
    unreadable = broken.toList()..sort((a, b) => b.compareTo(a));
  }

  /// The tags of Kronoblok, for choosing the one that means sleep.
  Future<List<ActivityTag>> tags(Sources sources) async {
    final root = directory;
    if (root == null || sources.kronoblok == null) return const [];
    final journal = await _journal(root, sources.kronoblok!);
    return journal.$1.values.toList();
  }

  static Future<(Map<String, ActivityTag>, Map<String, String>)> _journal(
    DataDirectory root,
    String path,
  ) async {
    final source = await _need(root, path);
    final value = jsonDecode(
      source.startsWith('\uFEFF') ? source.substring(1) : source,
    );
    if (value is Map && value['schema'] == 1) {
      final state = Journal.decode(source);
      return (state.tags, state.slots);
    }
    final journal = Journal(file: DataFile(root, path));
    try {
      await journal.refresh();
      return (journal.state.tags, journal.state.slots);
    } finally {
      journal.dispose();
    }
  }

  /// A tool in use whose file is not there may still be syncing, so the issue
  /// waits for it rather than reporting that nothing happened.
  static Future<String> _need(DataDirectory root, String path) async =>
      await root.read(path) ??
      (throw FormatException(
        '$path is missing, so the next issue is waiting.',
      ));

  /// Reads every tool once, for as many weeks as are due.
  Future<Facts Function(Week week, Archive archive)> _gather(
    DataDirectory root,
    Sources sources,
    DateTime now,
  ) async {
    final conflicted = <String>{};
    Future<List<String>> copies(String path) async {
      final slash = path.lastIndexOf('/'), name = path.substring(slash + 1);
      final dot = name.lastIndexOf('.');
      final stem = dot < 0 ? name : name.substring(0, dot);
      return [
        for (final entry in await root.list(
          slash < 0 ? '' : path.substring(0, slash),
        ))
          if (!entry.isDirectory &&
              entry.name.startsWith('$stem.sync-conflict-'))
            entry.path,
      ];
    }

    Future<String?> read(String app, String? path) async {
      if (path == null) return null;
      if ((await copies(path)).isNotEmpty) conflicted.add(app);
      return _need(root, path);
    }

    final loaded = await _loadState(root), state = loaded.$2;
    final before = state.encode();
    final tasks = await read(plainTasks, sources.tasks);
    final media = await read(mochaList, sources.media);
    final records = tasks == null
        ? null
        : _observe(state, plainTasks, sources.tasks!, tasks, now).tasks;
    if (media != null) _observe(state, mochaList, sources.media!, media, now);
    if (state.encode() != before) await _saveState(root, loaded);
    final entries = media == null ? null : MediaDocument.decode(media).entries;

    final journal = sources.kronoblok == null
        ? null
        : await _journal(root, sources.kronoblok!);
    final daymark = await read('Daymark', sources.daymark);
    final tally = await read('Tally', sources.tally);
    MeigenDocument? meigen;
    if (sources.meigen case final path?) {
      meigen = MeigenDocument.decode(await _need(root, path));
      for (final copy in await copies(path)) {
        if (await root.read(copy) case final other?) {
          meigen = meigen!.merge(MeigenDocument.decode(other));
        }
      }
    }
    final daymarks = daymark == null ? null : DaymarkDocument.decode(daymark);
    final tallies = tally == null ? null : TallyDocument.decode(tally);
    final history = History(await _history(root), state.gaps);

    final zone = this.zone, settings = this.settings!;
    return (week, archive) => Facts(
      week: week,
      coveredFrom: settings.startedAt,
      history: history,
      archive: archive,
      tasks: records,
      media: entries,
      tags: journal?.$1,
      slots: journal?.$2 ?? const {},
      sleepTag: journal == null ? null : settings.sleepIn(journal.$1),
      daymark: daymarks,
      // Dates may have been changed or archived since; soon after, they are
      // taken for what they were.
      daymarkCurrent: now.isBefore(week.next.end),
      tally: tallies,
      meigen: meigen,
      quotes: settings.quotes,
      conflicted: conflicted,
      zoneReliable:
          [
            week.start,
            week.end,
            now,
          ].every((at) => _offset(at) == zone.offset(at)) &&
          (meigen?.lines ?? const []).every(
            (line) =>
                !week.contains(line.at) ||
                _writtenOffset(line) == zone.offset(line.at),
          ),
    );
  }

  static Duration _writtenOffset(MeigenLine line) => DateTime.parse(
    '${line.written.substring(0, 23)}Z',
  ).difference(line.at.toUtc());
}
