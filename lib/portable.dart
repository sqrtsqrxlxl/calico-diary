import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'model.dart';

const storageChannel = MethodChannel('app.kronoblok/storage');

class DataChanged implements Exception {
  const DataChanged();
  @override
  String toString() =>
      'This file changed outside the app. Reload before saving.';
}

class DataEntry {
  const DataEntry(this.path, this.isDirectory);
  final String path;
  final bool isDirectory;
  String get name => path.split('/').last;
}

abstract class DataDirectory {
  String get location;
  String get label;
  Future<List<DataEntry>> list([String path = '']);
  Future<String?> read(String path);
  Future<void> write(String path, String contents, {required String? expected});

  /// Deletes a file, or a folder only when it is already empty. A missing
  /// entry is not an error; a folder with contents is never removed.
  Future<void> remove(String path);

  static Future<DataDirectory> open(String location) async {
    if (!location.startsWith('content:')) return DiskDirectory(location);
    final label = await storageChannel.invokeMethod<String>('folderLabel', {
      'uri': location,
    });
    return AndroidDirectory(location, label ?? 'My App Data');
  }

  static Future<DataDirectory?> pick() async {
    final location = await storageChannel.invokeMethod<String>('pickFolder');
    return location == null ? null : open(location);
  }
}

void validateDataPath(String path, {bool allowEmpty = false}) {
  if (allowEmpty && path.isEmpty) return;
  if (path.isEmpty ||
      path.contains('\\') ||
      path.contains(':') ||
      path
          .split('/')
          .any((part) => part.isEmpty || part == '.' || part == '..')) {
    throw ArgumentError('Invalid relative data path');
  }
}

class DiskDirectory extends DataDirectory {
  DiskDirectory(this.location);
  @override
  final String location;
  @override
  String get label => location;
  String _path(String path) {
    validateDataPath(path, allowEmpty: true);
    return path.isEmpty
        ? location
        : '$location${Platform.pathSeparator}${path.replaceAll('/', Platform.pathSeparator)}';
  }

  @override
  Future<List<DataEntry>> list([String path = '']) async {
    final directory = Directory(_path(path));
    final result = <DataEntry>[];
    await for (final item in directory.list(followLinks: false)) {
      if (item is Link) continue;
      final name = item.uri.pathSegments.where((p) => p.isNotEmpty).last;
      if (name.startsWith('.')) continue;
      result.add(
        DataEntry(path.isEmpty ? name : '$path/$name', item is Directory),
      );
    }
    return result
      ..sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
  }

  @override
  Future<String?> read(String path) async {
    final file = File(_path(path));
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    final bom =
        bytes.length >= 3 &&
        bytes[0] == 239 &&
        bytes[1] == 187 &&
        bytes[2] == 191;
    return '${bom ? '\uFEFF' : ''}${utf8.decode(bytes)}';
  }

  @override
  Future<void> write(
    String path,
    String contents, {
    required String? expected,
  }) async {
    final root = Directory(location);
    if (!await root.exists()) {
      throw const FileSystemException('Data folder is unavailable');
    }
    final file = File(_path(path));
    if (await read(path) != expected) throw const DataChanged();
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.${newId()}.tmp');
    try {
      await temp.writeAsString(contents, flush: true);
      if (await read(path) != expected) throw const DataChanged();
      await temp.rename(file.path);
    } finally {
      if (await temp.exists()) await temp.delete();
    }
  }

  @override
  Future<void> remove(String path) async {
    validateDataPath(path);
    final target = _path(path);
    switch (await FileSystemEntity.type(target, followLinks: false)) {
      case FileSystemEntityType.notFound:
        return;
      case FileSystemEntityType.file:
        await File(target).delete();
      case FileSystemEntityType.directory:
        // Not recursive: fails if anything, even a hidden file, is left.
        await Directory(target).delete();
      default:
        throw FileSystemException('Refusing to remove a link', target);
    }
  }
}

class AndroidDirectory extends DataDirectory {
  AndroidDirectory(this.location, this.label);
  @override
  final String location;
  @override
  final String label;
  @override
  Future<List<DataEntry>> list([String path = '']) async {
    validateDataPath(path, allowEmpty: true);
    final rows = await storageChannel.invokeListMethod<dynamic>(
      'listDirectory',
      {'uri': location, 'path': path},
    );
    return rows!
        .map(
          (row) => DataEntry(row['path'] as String, row['directory'] as bool),
        )
        .toList();
  }

  @override
  Future<String?> read(String path) {
    validateDataPath(path);
    return storageChannel.invokeMethod<String>('readFile', {
      'uri': location,
      'path': path,
    });
  }

  @override
  Future<void> write(
    String path,
    String contents, {
    required String? expected,
  }) async {
    validateDataPath(path);
    try {
      await storageChannel.invokeMethod('writeFile', {
        'uri': location,
        'path': path,
        'contents': contents,
        'expected': expected,
      });
    } on PlatformException catch (error) {
      if (error.code == 'CONFLICT') throw const DataChanged();
      rethrow;
    }
  }

  @override
  Future<void> remove(String path) async {
    validateDataPath(path);
    await storageChannel.invokeMethod('removeEntry', {
      'uri': location,
      'path': path,
    });
  }
}

class DataFile {
  const DataFile(this.directory, this.path);
  final DataDirectory directory;
  final String path;
  String get displayPath => '${directory.label}/$path';
  Future<String?> read() => directory.read(path);
  Future<void> write(String contents, {required String? expected}) =>
      directory.write(path, contents, expected: expected);
}

Future<Directory> appSupportDirectory() async =>
    Directory((await storageChannel.invokeMethod<String>('supportDirectory'))!);

Future<void> saveDeviceSettings(File file, Map<String, dynamic> value) async {
  await file.parent.create(recursive: true);
  final temporary = File('${file.path}.tmp');
  await temporary.writeAsString(jsonEncode(value), flush: true);
  await temporary.rename(file.path);
}
