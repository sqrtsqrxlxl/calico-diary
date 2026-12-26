import 'dart:convert';
import 'dart:io';

import 'events.dart';
import 'identity.dart';

/// One change that reached a tool's file, waiting to be written in the log.
class Dispatch {
  const Dispatch({
    required this.id,
    required this.folder,
    required this.app,
    required this.path,
    required this.at,
    required this.before,
    required this.after,
    this.hint = const TaskHint(),
    this.undo = false,
  });
  final String id, folder, app, path, before, after;
  final DateTime at;
  final TaskHint hint;
  final bool undo;

  Map<String, Object?> toJson() => {
    'folder': folder,
    'app': app,
    'path': path,
    'atUtc': fullStamp(at),
    'before': before,
    'after': after,
    'hint': hint,
    'undo': undo,
  };
  factory Dispatch.fromJson(String id, Map<String, dynamic> value) => Dispatch(
    id: id,
    folder: value['folder'] as String,
    app: value['app'] as String,
    path: value['path'] as String,
    at: DateTime.parse(value['atUtc'] as String),
    before: value['before'] as String,
    after: value['after'] as String,
    hint: TaskHint.fromJson(Map<String, dynamic>.from(value['hint'] as Map)),
    undo: value['undo'] as bool,
  );
}

/// Changes on this device that the log does not have yet. Each is a file of
/// its own in the app's private folder, so closing the app loses none and the
/// Android widget can leave one while the app is not running. Without a folder
/// they are only held in memory.
class Outbox {
  Outbox([this.folder]);
  final Directory? folder;
  final Map<String, Dispatch> _held = {};

  Future<void> add(Dispatch item) async {
    final folder = this.folder;
    if (folder == null) {
      _held[item.id] = item;
      return;
    }
    await folder.create(recursive: true);
    final file = File('${folder.path}/${item.id}.json');
    final temp = File('${file.path}.tmp');
    await temp.writeAsString(jsonEncode(item), flush: true);
    await temp.rename(file.path);
  }

  /// What is waiting for the data folder at [location], oldest first.
  Future<List<Dispatch>> waiting(String location) async {
    final items = [..._held.values];
    final folder = this.folder;
    if (folder != null && await folder.exists()) {
      await for (final entry in folder.list()) {
        if (entry is! File || !entry.path.endsWith('.json')) continue;
        final name = entry.uri.pathSegments.last;
        try {
          items.add(
            Dispatch.fromJson(
              name.substring(0, name.length - 5),
              Map<String, dynamic>.from(
                jsonDecode(await entry.readAsString()) as Map,
              ),
            ),
          );
        } catch (_) {
          // Unreadable, so it can never be used. The change itself is safe in
          // the tool's file and will be noticed there.
          await entry.delete();
        }
      }
    }
    return items.where((item) => item.folder == location).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
  }

  Future<void> remove(Dispatch item) async {
    _held.remove(item.id);
    final folder = this.folder;
    if (folder == null) return;
    final file = File('${folder.path}/${item.id}.json');
    if (await file.exists()) await file.delete();
  }
}
