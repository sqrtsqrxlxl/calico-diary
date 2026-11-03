import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'model.dart';

final eventName = RegExp(r'^evt-[a-f0-9]{32}\.json$');
const storageChannel = MethodChannel('app.kronoblok/storage');

abstract interface class EventFolder {
  Future<Map<String, String>> read();
  Future<void> write(String name, String contents);
}

class DiskFolder implements EventFolder {
  DiskFolder(String root)
    : directory = Directory('$root${Platform.pathSeparator}events');
  final Directory directory;

  @override
  Future<Map<String, String>> read() async {
    if (!await directory.exists()) return {};
    final result = <String, String>{};
    await for (final entry in directory.list()) {
      final name = entry.uri.pathSegments.last;
      if (entry is File && eventName.hasMatch(name)) {
        result[name] = await entry.readAsString();
      }
    }
    return result;
  }

  @override
  Future<void> write(String name, String contents) async {
    if (!eventName.hasMatch(name)) {
      throw ArgumentError('Invalid event filename');
    }
    await directory.create(recursive: true);
    final target = File('${directory.path}${Platform.pathSeparator}$name');
    if (await target.exists()) {
      if (await target.readAsString() != contents) {
        throw StateError('Conflicting event $name');
      }
      return;
    }
    final temp = File('${target.path}.${newId()}.tmp');
    await temp.writeAsString(contents, flush: true);
    await temp.rename(target.path);
  }
}

class AndroidFolder implements EventFolder {
  const AndroidFolder(this.uri);
  final String uri;

  @override
  Future<Map<String, String>> read() async => Map<String, String>.from(
    await storageChannel.invokeMethod('readEvents', {'uri': uri}) as Map,
  );
  @override
  Future<void> write(String name, String contents) =>
      storageChannel.invokeMethod('writeEvent', {
        'uri': uri,
        'name': name,
        'contents': contents,
      });
}

/// The app always writes locally first. Shared folders receive only immutable events.
/// Serialization keeps edits, folder changes, and background refreshes from racing.
class Journal extends ChangeNotifier {
  Journal({
    required this.local,
    this.configFile,
    EventFolder Function(String)? folderFactory,
  }) : folderFactory =
           folderFactory ??
           ((path) =>
               Platform.isAndroid ? AndroidFolder(path) : DiskFolder(path));

  final EventFolder local;
  final File? configFile;
  final EventFolder Function(String) folderFactory;
  final Map<String, JournalEvent> _events = {};
  JournalState state = JournalState([]);
  EventFolder? _shared;
  String? sharedPath;
  String? syncError;
  DateTime? lastSync;
  bool busy = false;
  bool _closed = false;
  Future<void> _queue = Future.value();
  final List<List<Change>> _undo = [];
  bool get canUndo => _undo.isNotEmpty;

  static Future<Journal> open() async {
    final support = Directory(
      (await storageChannel.invokeMethod<String>('supportDirectory'))!,
    );
    final journal = Journal(
      local: DiskFolder('${support.path}${Platform.pathSeparator}data'),
      configFile: File('${support.path}${Platform.pathSeparator}settings.json'),
    );
    await journal.initialize();
    return journal;
  }

  void _notify() {
    if (!_closed) notifyListeners();
  }

  Future<T> _serial<T>(Future<T> Function() operation) {
    final result = _queue.then((_) => operation());
    _queue = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<void> initialize() => _serial(() async {
    _merge(await local.read());
    if (configFile != null && await configFile!.exists()) {
      final config = jsonDecode(await configFile!.readAsString()) as Map;
      sharedPath = config['sharedPath'] as String?;
      if (sharedPath != null) _shared = folderFactory(sharedPath!);
    }
    await _sync();
    // Starter tags are deterministic, so fresh devices use the same identifiers.
    if (_events.isEmpty) {
      await _append(
        presets['Everyday']!
            .map((tag) => Change('tag', tag.id, tag.toJson()))
            .toList(),
        clock: 1,
      );
      await _sync();
    }
    _notify();
  });

  List<JournalEvent> _decode(Map<String, String> files) {
    final decoded = files.entries
        .map((entry) => JournalEvent.decode(entry.value, entry.key))
        .toList();
    for (final event in decoded) {
      final previous = _events[event.id];
      if (previous != null && previous.encode() != event.encode()) {
        throw FormatException(
          'Conflicting event ${event.filename}. The file has been preserved.',
        );
      }
    }
    return decoded;
  }

  void _merge(Map<String, String> files) {
    for (final event in _decode(files)) {
      _events[event.id] = event;
    }
    state = JournalState(_events.values);
  }

  Future<void> _append(List<Change> changes, {int? clock}) async {
    if (changes.isEmpty) return;
    final event = JournalEvent(
      id: newId(),
      clock:
          clock ??
          max(DateTime.now().toUtc().microsecondsSinceEpoch, state.clock + 1),
      changes: changes,
    );
    await local.write(event.filename, event.encode());
    _events[event.id] = event;
    state = JournalState(_events.values);
    _notify();
  }

  Future<void> _sync() async {
    if (_shared == null) {
      syncError = null;
      return;
    }
    busy = true;
    _notify();
    try {
      final incoming = await _shared!.read();
      // Persist incoming events before advertising the merge as complete.
      for (final event in _decode(incoming)) {
        if (!_events.containsKey(event.id)) {
          await local.write(event.filename, event.encode());
          _events[event.id] = event;
        }
      }
      state = JournalState(_events.values);
      for (final event in _events.values) {
        if (!incoming.containsKey(event.filename)) {
          await _shared!.write(event.filename, event.encode());
        }
      }
      lastSync = DateTime.now();
      syncError = null;
    } catch (error) {
      syncError = 'Saved on this device. Folder sync failed: $error';
    } finally {
      state = JournalState(_events.values);
      busy = false;
      _notify();
    }
  }

  Future<void> refresh() => _serial(() async {
    _merge(await local.read());
    await _sync();
    _notify();
  });

  Future<void> paint(DateTime day, Iterable<int> slots, String? tagId) =>
      _serial(() async {
        final changes = <Change>[];
        final undo = <Change>[];
        for (final slot in slots.toSet()) {
          if (slot < 0 || slot > 47) throw RangeError.range(slot, 0, 47);
          final key = slotKey(day, slot);
          final previous = state.slots[key];
          if (previous == tagId) continue;
          changes.add(Change('slot', key, tagId));
          undo.add(Change('slot', key, previous));
        }
        if (changes.isEmpty) return;
        await _append(changes);
        _undo.add(undo);
        if (_undo.length > 30) _undo.removeAt(0);
        _notify();
        await _sync();
      });

  Future<void> undo() => _serial(() async {
    if (_undo.isEmpty) return;
    await _append(_undo.last);
    _undo.removeLast();
    _notify();
    await _sync();
  });

  Future<void> saveTag(ActivityTag tag) => _serial(() async {
    if (tag.name.trim().isEmpty || tag.name.length > 40) {
      throw ArgumentError('Enter a tag name (1–40 characters)');
    }
    await _append([Change('tag', tag.id, tag.toJson())]);
    await _sync();
  });

  Future<void> addPreset(String name) => _serial(() async {
    final changes = presets[name]!
        .where((tag) => !state.tags.containsKey(tag.id))
        .map((tag) => Change('tag', tag.id, tag.toJson()))
        .toList();
    await _append(changes);
    await _sync();
  });

  Future<String?> pickFolder() async {
    return storageChannel.invokeMethod<String>('pickFolder');
  }

  Future<void> connect(String path) => _serial(() async {
    final candidate = folderFactory(path);
    final incoming = await candidate.read();
    // Validate the new folder before changing the persisted connection.
    for (final file in incoming.entries) {
      final event = JournalEvent.decode(file.value, file.key);
      final existing = _events[event.id];
      if (existing != null && existing.encode() != event.encode()) {
        throw FormatException('Conflicting event ${event.filename}');
      }
    }
    await _saveConfig(path);
    _shared = candidate;
    sharedPath = path;
    await _sync();
  });

  Future<void> disconnect() => _serial(() async {
    await _saveConfig(null);
    _shared = null;
    sharedPath = null;
    syncError = null;
    _notify();
  });

  Future<void> _saveConfig(String? path) async {
    if (configFile == null) return;
    await configFile!.parent.create(recursive: true);
    // Small, device-local configuration; journal data never lives here.
    final temporary = File('${configFile!.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({'sharedPath': path}),
      flush: true,
    );
    await temporary.rename(configFile!.path);
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
