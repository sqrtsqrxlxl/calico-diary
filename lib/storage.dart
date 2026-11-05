import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'model.dart';
import 'portable.dart';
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
        fileError = '$error';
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
      throw const FormatException(
        'Cannot read the Kronoblok database. The file has been preserved.',
      );
    }
  }

  static String encode(JournalState value) =>
      '${const JsonEncoder.withIndent('  ').convert({'schema': 1, 'app': 'kronoblok', 'revision': newId(), 'clock': max(1, value.clock), 'tags': value.tags.values.map((tag) => tag.toJson()).toList(), 'slots': value.slots})}\n';

  Future<void> initialize({
    bool createIfMissing = true,
    JournalState? initial,
  }) => _serial(() async {
    final source = await file.read();
    if (source != null) {
      state = decode(source);
      _source = source;
      return;
    }
    if (!createIfMissing) {
      throw const FileSystemException(
        'Your data file is missing. Choose its folder again.',
      );
    }
    final seeded = initial ?? JournalState([]);
    if (initial == null) {
      for (final tag in presets['Everyday']!) {
        seeded.tags[tag.id] = tag;
      }
    }
    final next = encode(seeded);
    await file.write(next, expected: null);
    state = decode(next);
    _source = next;
  });

  Future<void> refresh() => _serial(() async {
    final next = await file.read();
    if (next == null) {
      throw const FileSystemException('Your data file is missing.');
    }
    if (next == _source) return;
    final decoded = decode(next);
    state = decoded;
    _source = next;
    _undo.clear();
  });

  Future<void> _commit(List<Change> changes) async {
    if (changes.isEmpty) return;
    if (_source == null) throw StateError('Open a database first.');
    final next = JournalState([]);
    next.tags.addAll(state.tags);
    next.slots.addAll(state.slots);
    next.clock = max(
      DateTime.now().toUtc().microsecondsSinceEpoch,
      state.clock + 1,
    );
    for (final change in changes) {
      if (change.kind == 'tag') {
        next.tags[change.key] = ActivityTag.fromJson(
          Map<String, dynamic>.from(change.value as Map),
        );
      } else if (change.value == null) {
        next.slots.remove(change.key);
      } else {
        next.slots[change.key] = change.value as String;
      }
    }
    final contents = encode(next);
    final validated = decode(contents);
    await file.write(contents, expected: _source);
    state = validated;
    _source = contents;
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

  Future<void> undo() => _serial(() async {
    if (_undo.isEmpty) return;
    await _commit(_undo.last);
    _undo.removeLast();
  });
  Future<void> saveTag(ActivityTag tag) =>
      _serial(() => _commit([Change('tag', tag.id, tag.toJson())]));
  Future<void> addPreset(String name) => _serial(
    () => _commit(
      presets[name]!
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
