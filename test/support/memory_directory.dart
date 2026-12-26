import 'dart:typed_data';

import 'package:calico/portable.dart';

class MemoryDirectory extends DataDirectory {
  final Map<String, String> files = {};
  bool unavailable = false;
  bool writeBlocked = false;
  @override
  String get location => 'memory';
  @override
  String get label => 'My App Data';
  @override
  Future<String?> read(String path) async {
    if (unavailable) throw StateError('Folder unavailable');
    return files[path];
  }

  @override
  Future<void> write(
    String path,
    String contents, {
    required String? expected,
  }) async {
    if (unavailable || writeBlocked) throw StateError('Cannot save');
    if (files[path] != expected) throw const DataChanged();
    files[path] = contents;
  }

  /// Pictures, which are listed with the text files.
  final Map<String, Uint8List> pictures = {};

  @override
  Future<Uint8List?> readBytes(String path) async {
    if (unavailable) throw StateError('Folder unavailable');
    return pictures[path];
  }

  @override
  Future<void> writeBytes(String path, Uint8List bytes) async {
    if (unavailable || writeBlocked) throw StateError('Cannot save');
    if (pictures.containsKey(path)) throw const DataChanged();
    pictures[path] = bytes;
  }

  @override
  Future<void> remove(String path) async {
    if (unavailable || writeBlocked) throw StateError('Cannot remove');
    if (files.remove(path) != null || pictures.remove(path) != null) return;
    if (files.keys.any((key) => key.startsWith('$path/'))) {
      throw StateError('Folder is not empty');
    }
  }

  @override
  Future<List<DataEntry>> list([String path = '']) async {
    if (unavailable) throw StateError('Folder unavailable');
    final prefix = path.isEmpty ? '' : '$path/';
    final result = <String, bool>{};
    for (final key in [
      ...files.keys,
      ...pictures.keys,
    ].where((key) => key.startsWith(prefix))) {
      final rest = key.substring(prefix.length);
      final name = rest.split('/').first;
      result['$prefix$name'] = rest.contains('/');
    }
    return result.entries
        .map((entry) => DataEntry(entry.key, entry.value))
        .toList();
  }
}
