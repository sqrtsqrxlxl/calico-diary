import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'journey.dart';
import 'model.dart';
import 'portable.dart';
import 'l10n/l10n.dart';
export 'portable.dart'
    show DataChanged, DataFile, DataDirectory, DiskDirectory, storageChannel;

class Journal extends ChangeNotifier {
  Journal({required this.file});
  final DataFile file;
  JournalState state = JournalState([]);
  String? fileError;
  bool busy = false;
  bool _closed = false;
  String? _source;
  Map<String, dynamic> _metadata = {};
  final Map<String, String> _monthSources = {};
  Future<void> _queue = Future.value();
  final List<List<Change>> _undo = [];
  bool get canUndo => _undo.isNotEmpty;

  void _notify() {
    if (!_closed) notifyListeners();
  }

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _queue.then((_) async {
      busy = true;
      try {
        final value = await operation();
        fileError = null;
        return value;
      } catch (error) {
        fileError = describeError(error);
        rethrow;
      } finally {
        busy = false;
        _notify();
      }
    });
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  static JournalState decode(String source) {
    try {
      final value =
          jsonDecode(source.startsWith('\uFEFF') ? source.substring(1) : source)
              as Map<String, dynamic>;
      if (value['schema'] != 1 ||
          value['app'] != 'kronoblok' ||
          value['revision'] is! String ||
          !RegExp(r'^[a-f0-9]{32}$').hasMatch(value['revision'])) {
        throw const FormatException();
      }
      final changes = <Change>[
        for (final tag in value['tags'] as List)
          Change('tag', tag['id'] as String, tag),
        for (final entry in (value['slots'] as Map<String, dynamic>).entries)
          Change('slot', entry.key, entry.value),
      ];
      final clock = value['clock'] as int;
      if (clock < 1) throw const FormatException();
      if (changes.isEmpty) return JournalState([]);
      final event = JournalEvent(id: '0' * 32, clock: clock, changes: changes);
      return JournalState([
        JournalEvent.decode(event.encode(), event.filename),
      ]);
    } catch (_) {
      throw FormatException(tr.fileCannotReadTheKronoblokDatabaseThe);
    }
  }

  static String encode(JournalState value) =>
      '${const JsonEncoder.withIndent('  ').convert({'schema': 1, 'app': 'kronoblok', 'revision': newId(), 'clock': max(1, value.clock), 'tags': value.tags.values.map((tag) => tag.toJson()).toList(), 'slots': value.slots})}\n';

  String get monthDirectory =>
      '${file.path.replaceFirst(RegExp(r'\.json$', caseSensitive: false), '')}.months';
  String monthPath(String month) => '$monthDirectory/$month.json';

  static Map<String, dynamic> _json(String source) {
    try {
      return Map<String, dynamic>.from(
        jsonDecode(source.startsWith('\uFEFF') ? source.substring(1) : source)
            as Map,
      );
    } catch (_) {
      throw FormatException(tr.fileCannotReadTheKronoblokDatabaseThe);
    }
  }

  static String _encodeJson(Map<String, dynamic> value) =>
      '${const JsonEncoder.withIndent('  ').convert(value)}\n';

  static JournalState _metadataState(Map<String, dynamic> value) {
    if (value['schema'] != 2 ||
        value['app'] != 'kronoblok' ||
        value['storage'] != 'monthly') {
      throw FormatException(tr.fileUnsupportedKronoblokFormatTheFilesHave);
    }
    return decode(
      jsonEncode({...value, 'schema': 1, 'slots': <String, String>{}}),
    );
  }

  static JournalState _monthState(String source, String month) {
    try {
      final value = _json(source);
      final date = DateTime.tryParse('$month-01');
      if (value['schema'] != 1 ||
          value['app'] != 'kronoblok_month' ||
          value['month'] != month ||
          date == null ||
          dayKey(date) != '$month-01') {
        throw const FormatException();
      }
      final slots = Map<String, dynamic>.from(value['slots'] as Map);
      if (slots.entries.any(
        (entry) => !entry.key.startsWith('$month-') || entry.value is! String,
      )) {
        throw const FormatException();
      }
      final state = decode(
        jsonEncode({...value, 'app': 'kronoblok', 'tags': <Object>[]}),
      );
      for (final entry in value['journeys'] as List? ?? const []) {
        final journey = Journey.fromJson(Map<String, dynamic>.from(entry));
        if (journey.month != month || state.journeys.containsKey(journey.id)) {
          throw const FormatException();
        }
        state.journeys[journey.id] = journey;
      }
      return state;
    } catch (_) {
      throw FormatException(tr.fileCannotReadKronoblokDataForThe(month: month));
    }
  }

  Future<List<String>> _months() async {
    var parentPath = '';
    for (final part in monthDirectory.split('/')) {
      final entries = await file.directory.list(parentPath);
      final folder = entries.where((entry) => entry.name == part).firstOrNull;
      if (folder == null) return [];
      if (!folder.isDirectory) {
        throw FileSystemException(tr.fileTheMonthlyDataPathIsNot);
      }
      parentPath = folder.path;
    }
    final entries = await file.directory.list(monthDirectory);
    return [
      for (final entry in entries)
        if (!entry.isDirectory &&
            RegExp(r'^\d{4}-\d{2}\.json$').hasMatch(entry.name))
          entry.name.substring(0, 7),
    ]..sort();
  }

  Map<String, dynamic> _newMetadata(JournalState value) => {
    ..._metadata,
    'schema': 2,
    'app': 'kronoblok',
    'storage': 'monthly',
    'revision': newId(),
    'clock': max(1, value.clock),
    'tags': value.tags.values.map((tag) => tag.toJson()).toList(),
  };

  Future<void> _createMonthly(
    JournalState original,
    String? legacySource,
  ) async {
    if (legacySource != null) {
      final revision = _json(legacySource)['revision'] as String;
      final backup = DataFile(file.directory, '${file.path}.v1-$revision.bak');
      final existing = await backup.read();
      if (existing == null) {
        await backup.write(legacySource, expected: null);
      } else if (existing != legacySource) {
        throw const DataChanged();
      }
    } else if ((await _months()).isNotEmpty) {
      throw FileSystemException(tr.fileMonthlyHistoryExistsButItsSettings);
    }
    final grouped = <String, Map<String, String>>{};
    for (final entry in original.slots.entries) {
      (grouped[entry.key.substring(0, 7)] ??= {})[entry.key] = entry.value;
    }
    final existingMonths = await _months();
    if (existingMonths.any((month) => !grouped.containsKey(month))) {
      throw const DataChanged();
    }
    for (final entry in grouped.entries) {
      final monthFile = DataFile(file.directory, monthPath(entry.key));
      final previous = await monthFile.read();
      if (previous != null) {
        // An interrupted migration can resume, but cannot overwrite a differing file.
        if (!mapEquals(_monthState(previous, entry.key).slots, entry.value)) {
          throw const DataChanged();
        }
        continue;
      }
      await monthFile.write(
        _encodeJson({
          'schema': 1,
          'app': 'kronoblok_month',
          'revision': newId(),
          'clock': max(1, original.clock),
          'month': entry.key,
          'slots': entry.value,
        }),
        expected: null,
      );
    }
    // Publish schema 2 last. Until then the original schema 1 file is authoritative.
    final metadata = _newMetadata(original);
    final contents = _encodeJson(metadata);
    _metadataState(metadata);
    await file.write(contents, expected: legacySource);
  }

  Future<void> _loadMonthly(String source) async {
    final metadata = _json(source);
    _metadataState(metadata);
    final months = await _months();
    if (_monthSources.keys.any((month) => !months.contains(month))) {
      throw FileSystemException(tr.fileAMonthlyHistoryFileIsMissing);
    }
    final sources = <String, String>{};
    final read = await file.directory.readAll(monthDirectory, [
      for (final month in months) '$month.json',
    ]);
    for (final (i, contents) in read.indexed) {
      if (contents == null) throw const DataChanged();
      sources[months[i]] = contents;
    }
    // Refuse a mixed snapshot if settings changed while the months were being read.
    if (await file.read() != source) throw const DataChanged();
    final changed = source != _source || !mapEquals(sources, _monthSources);
    if (!changed) return;
    final loaded = _metadataState(metadata);
    for (final entry in sources.entries) {
      final monthly = _monthState(entry.value, entry.key);
      loaded.slots.addAll(monthly.slots);
      loaded.journeys.addAll(monthly.journeys);
      loaded.clock = max(loaded.clock, monthly.clock);
    }
    state = loaded;
    _metadata = metadata;
    _source = source;
    _monthSources
      ..clear()
      ..addAll(sources);
    _undo.clear();
  }

  Future<void> initialize({
    bool createIfMissing = true,
    JournalState? initial,
  }) => _serial(() async {
    var source = await file.read();
    if (source != null) {
      if (_json(source)['schema'] == 1) {
        await _createMonthly(decode(source), source);
        source = (await file.read())!;
      }
      await _loadMonthly(source);
      return;
    }
    if (!createIfMissing) {
      throw FileSystemException(tr.fileYourDataFileIsMissingChoose);
    }
    final seeded = initial ?? JournalState([]);
    if (initial == null) {
      for (final tag in presetTags('Everyday')) {
        seeded.tags[tag.id] = tag;
      }
    }
    await _createMonthly(seeded, null);
    await _loadMonthly((await file.read())!);
  });

  Future<void> refresh() => _serial(() async {
    final next = await file.read();
    if (next == null) {
      throw FileSystemException(tr.fileYourDataFileIsMissing);
    }
    await _loadMonthly(next);
  });

  Future<void> _commit(List<Change> changes) async {
    if (changes.isEmpty) return;
    if (_source == null) throw StateError(tr.fileOpenADataFileFirst);
    if (await file.read() != _source) throw const DataChanged();
    final clock = max(
      DateTime.now().toUtc().microsecondsSinceEpoch,
      state.clock + 1,
    );
    if (changes.every((change) => change.kind == 'tag')) {
      final next = JournalState([])..tags.addAll(state.tags);
      next.clock = clock;
      for (final change in changes) {
        next.tags[change.key] = ActivityTag.fromJson(
          Map<String, dynamic>.from(change.value as Map),
        );
      }
      final metadata = _newMetadata(next);
      final checked = _metadataState(metadata);
      final contents = _encodeJson(metadata);
      await file.write(contents, expected: _source);
      state.tags
        ..clear()
        ..addAll(checked.tags);
      state.clock = clock;
      _metadata = metadata;
      _source = contents;
      return;
    }
    final month = changes.first.key.substring(0, 7);
    if (changes.any(
      (change) => switch (change.kind) {
        'slot' => !change.key.startsWith('$month-'),
        'journey' => !change.key.startsWith('$month/'),
        _ => true,
      },
    )) {
      throw StateError(tr.fileAnActivityEditMustStayWithin);
    }
    final previous = _monthSources[month];
    final before = previous == null
        ? JournalState([])
        : _monthState(previous, month);
    final slots = Map.of(before.slots), journeys = Map.of(before.journeys);
    for (final change in changes) {
      if (change.kind == 'journey') {
        final id = change.key.substring(8);
        change.value == null
            ? journeys.remove(id)
            : journeys[id] = change.value as Journey;
      } else if (change.value == null) {
        slots.remove(change.key);
      } else {
        slots[change.key] = change.value as String;
      }
    }
    final contents = _encodeJson({
      if (previous != null) ..._json(previous),
      'schema': 1,
      'app': 'kronoblok_month',
      'revision': newId(),
      'clock': clock,
      'month': month,
      'slots': slots,
      // Left out until the month has one, so other months' files do not change.
      if (journeys.isNotEmpty || before.journeys.isNotEmpty)
        'journeys': [for (final journey in journeys.values) journey.toJson()],
    });
    final checked = _monthState(contents, month);
    await file.directory.write(monthPath(month), contents, expected: previous);
    state.slots.removeWhere((key, _) => key.startsWith('$month-'));
    state.slots.addAll(checked.slots);
    state.journeys.removeWhere((_, journey) => journey.month == month);
    state.journeys.addAll(checked.journeys);
    state.replan();
    state.clock = clock;
    _monthSources[month] = contents;
  }

  Future<void> paint(DateTime day, Iterable<int> slots, String? tagId) =>
      _serial(() async {
        final changes = <Change>[], undo = <Change>[];
        for (final slot in slots.toSet()) {
          if (slot < 0 || slot > 47) throw RangeError.range(slot, 0, 47);
          final key = slotKey(day, slot),
              previous = state.slots[slotKey(day, slot)];
          if (previous == tagId) continue;
          changes.add(Change('slot', key, tagId));
          undo.add(Change('slot', key, previous));
        }
        if (changes.isEmpty) return;
        await _commit(changes);
        _undo.add(undo);
        if (_undo.length > 30) _undo.removeAt(0);
      });

  /// Paints blocks anywhere on a page, which can run over two months.
  Future<void> paintCells(Iterable<Cell> cells, String? tagId) =>
      _serial(() async {
        final changes = <Change>[];
        final journeys = <String, Journey>{};
        for (final cell in cells.toSet()) {
          if (state.tagIn(cell) == tagId) continue;
          switch (cell) {
            case SlotCell(:final wall):
              changes.add(Change('slot', wallKey(wall), tagId));
            case JourneyCell(:final journey, :final index, :final aboard):
              final now = journeys[journey] ?? state.journeys[journey];
              if (now == null) continue;
              Map<int, String> put(Map<int, String> tags) => {
                for (final entry in tags.entries)
                  if (entry.key != index) entry.key: entry.value,
                index: ?tagId,
              };
              journeys[journey] = aboard
                  ? now.copyWith(aboard: put(now.aboard))
                  : now.copyWith(again: put(now.again));
          }
        }
        await _apply([
          ...changes,
          for (final journey in journeys.values)
            Change('journey', journey.key, journey),
        ]);
      });

  /// Adds journeys, replaces those with the same ID, and removes [removed].
  Future<void> saveJourneys(
    Iterable<Journey> journeys, {
    String? removed,
    bool joined = false,
  }) => _serial(() async {
    await _apply(joined: joined, [
      for (final journey in journeys) ...[
        // Leaving in another month moves it to that month's file.
        if (state.journeys[journey.id] case final before?
            when before.month != journey.month)
          Change('journey', before.key, null),
        Change('journey', journey.key, journey),
      ],
      if (state.journeys[removed] case final journey?)
        Change('journey', journey.key, null),
    ]);
  });

  Object? _current(Change change) => change.kind == 'slot'
      ? state.slots[change.key]
      : switch (state.journeys[change.key.substring(8)]) {
          final journey? when journey.key == change.key => journey,
          _ => null,
        };

  /// Commits changes as one step to undo, one month's file at a time. With
  /// [joined], they become part of the step before.
  Future<void> _apply(List<Change> changes, {bool joined = false}) async {
    if (changes.isEmpty) return;
    final undo = <Change>[];
    final before = {
      for (final change in changes)
        change: Change(change.kind, change.key, _current(change)),
    };
    try {
      for (final month in _byMonth(changes)) {
        await _commit(month);
        undo.addAll(month.map((change) => before[change]!));
      }
    } finally {
      if (undo.isNotEmpty) {
        // Setting up a new journey is undone together with adding it.
        final last = joined && _undo.isNotEmpty ? _undo.removeLast() : null;
        final known = {for (final change in last ?? <Change>[]) change.key};
        _undo.add([
          ...undo.where((change) => !known.contains(change.key)),
          ...?last,
        ]);
        if (_undo.length > 30) _undo.removeAt(0);
      }
    }
  }

  static Iterable<List<Change>> _byMonth(List<Change> changes) {
    final months = <String, List<Change>>{};
    for (final change in changes) {
      (months[change.key.substring(0, 7)] ??= []).add(change);
    }
    return months.values;
  }

  Future<void> undo() => _serial(() async {
    if (_undo.isEmpty) return;
    for (final month in _byMonth(_undo.last)) {
      await _commit(month);
    }
    _undo.removeLast();
  });
  Future<void> saveTag(ActivityTag tag) =>
      _serial(() => _commit([Change('tag', tag.id, tag.toJson())]));
  Future<void> addPreset(String name) => _serial(
    () => _commit(
      presetTags(name)
          .where((tag) => !state.tags.containsKey(tag.id))
          .map((tag) => Change('tag', tag.id, tag.toJson()))
          .toList(),
    ),
  );

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

Future<JournalState?> readLegacyJournal(
  DataDirectory directory, [
  String path = 'events',
]) async {
  List<DataEntry> entries;
  try {
    entries = await directory.list(path);
  } on FileSystemException {
    return null;
  }
  final events = <JournalEvent>[];
  for (final entry in entries) {
    if (!entry.isDirectory &&
        RegExp(r'^evt-[a-f0-9]{32}\.json$').hasMatch(entry.name)) {
      final source = await directory.read(entry.path);
      if (source != null) events.add(JournalEvent.decode(source, entry.name));
    }
  }
  return events.isEmpty ? null : JournalState(events);
}
