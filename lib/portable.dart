import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

import 'model.dart';
import 'l10n/l10n.dart';

/// Whether this is a build of what is still being tried out. It installs and
/// keeps its settings apart from calico itself.
const nightly = bool.fromEnvironment('CALICO_NIGHTLY');
const appName = nightly ? 'calico nightly' : 'calico';

const storageChannel = MethodChannel('app.kronoblok/storage');

/// Tells the Android home-screen widget where the data folder is and which
/// files the apps use. Elsewhere it does nothing.
Future<void> configureHomeWidget({
  String? folder,
  String? tasks,
  String? media,
  String? daymark,
  String? meigen,
}) async {
  if (!Platform.isAndroid) return;
  try {
    await storageChannel.invokeMethod<void>('widgetConfig', {
      'folder': folder,
      'tasks': tasks,
      'media': media,
      'daymark': daymark,
      'meigen': meigen,
    });
  } catch (_) {}
}

/// Redraws the home-screen widget after the app changed one of its files.
Future<void> refreshHomeWidget() async {
  if (!Platform.isAndroid) return;
  try {
    await storageChannel.invokeMethod<void>('widgetRefresh');
  } catch (_) {}
}

/// Tells the Android home-screen widget whether to note what it changes for the
/// Weekend Update. Elsewhere it does nothing.
Future<void> configureWeekendWidget({required bool enabled}) async {
  if (!Platform.isAndroid) return;
  try {
    await storageChannel.invokeMethod<void>('weekendConfig', enabled);
  } catch (_) {}
}

/// Tells the Android home-screen widgets and dialogs which language was chosen
/// in calico; null has them follow the device. Elsewhere it does nothing.
Future<void> configureNativeLanguage(String? id) async {
  if (!Platform.isAndroid) return;
  try {
    await storageChannel.invokeMethod<void>('setLanguage', id);
  } catch (_) {}
}

class DataChanged implements Exception {
  const DataChanged();
  @override
  String toString() => tr.fileThisFileChangedOutsideTheApp;
}

/// Turns an exception into a sentence a person can read: the message without
/// its Dart class name, and the operating system's reason when there is one.
String describeError(Object error) {
  if (error is FileSystemException) {
    final reason = error.osError?.message.trim() ?? '';
    final message = error.message.trim();
    if (reason.isEmpty) return message.isEmpty ? tr.fileFileError : message;
    final head = message.endsWith('.')
        ? message.substring(0, message.length - 1)
        : message;
    return head.isEmpty ? reason : '$head: $reason';
  }
  if (error is PlatformException) {
    return error.message ?? tr.fileTheSystemRefusedTheRequest(code: error.code);
  }
  final text = '$error'
      .replaceFirst(
        RegExp(
          r'^(Exception|Bad state|FormatException|Invalid argument\(s\)|'
          r'Unsupported operation): ',
        ),
        '',
      )
      .trim();
  return text.isEmpty || text == 'FormatException'
      ? tr.fileTheFileIsNotInA
      : text;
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

  /// The files called [names] in [folder], in the same order, with null for
  /// one that is missing.
  Future<List<String?>> readAll(String folder, List<String> names) async => [
    for (final name in names) await read('$folder/$name'),
  ];
  Future<void> write(String path, String contents, {required String? expected});

  /// A picture's bytes, or null when it is missing.
  Future<Uint8List?> readBytes(String path);

  /// Saves a new file; one that is already there is never replaced.
  Future<void> writeBytes(String path, Uint8List bytes);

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
    throw ArgumentError(tr.fileInvalidRelativeDataPath);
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
    try {
      return '${bom ? '\uFEFF' : ''}${utf8.decode(bytes)}';
    } on FormatException {
      // Without the byte numbers, which help nobody.
      throw FormatException(tr.fileTheFileIsNotInA);
    }
  }

  @override
  Future<void> write(
    String path,
    String contents, {
    required String? expected,
  }) async {
    final root = Directory(location);
    if (!await root.exists()) {
      throw FileSystemException(tr.fileDataFolderIsUnavailable);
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
  Future<Uint8List?> readBytes(String path) async {
    validateDataPath(path);
    final file = File(_path(path));
    return await file.exists() ? file.readAsBytes() : null;
  }

  @override
  Future<void> writeBytes(String path, Uint8List bytes) async {
    validateDataPath(path);
    if (!await Directory(location).exists()) {
      throw FileSystemException(tr.fileDataFolderIsUnavailable);
    }
    final file = File(_path(path));
    if (await file.exists()) throw const DataChanged();
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.${newId()}.tmp');
    try {
      await temp.writeAsBytes(bytes, flush: true);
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
        throw FileSystemException(tr.fileRefusingToRemoveALink, target);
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
  Future<String?> read(String path) async {
    validateDataPath(path);
    try {
      return await storageChannel.invokeMethod<String>('readFile', {
        'uri': location,
        'path': path,
      });
    } on PlatformException catch (error) {
      if (error.code != 'ENCODING') rethrow;
      throw FormatException(tr.fileTheFileIsNotInA);
    }
  }

  /// Looks through the folder once for all of them. Finding each file anew
  /// makes a long history take many seconds to open.
  @override
  Future<List<String?>> readAll(String folder, List<String> names) async {
    if (names.isEmpty) return [];
    for (final name in names) {
      validateDataPath('$folder/$name');
    }
    try {
      final contents = await storageChannel.invokeListMethod<String?>(
        'readFiles',
        {'uri': location, 'path': folder, 'names': names},
      );
      return contents!;
    } on PlatformException catch (error) {
      if (error.code != 'ENCODING') rethrow;
      throw FormatException(tr.fileTheFileIsNotInA);
    }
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
  Future<Uint8List?> readBytes(String path) {
    validateDataPath(path);
    return storageChannel.invokeMethod<Uint8List>('readBytes', {
      'uri': location,
      'path': path,
    });
  }

  @override
  Future<void> writeBytes(String path, Uint8List bytes) async {
    validateDataPath(path);
    await storageChannel.invokeMethod('writeBytes', {
      'uri': location,
      'path': path,
      'bytes': bytes,
    });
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

/// A picture chosen on this device, ready to copy into the data folder.
class PickedImage {
  const PickedImage(this.extension, this.bytes);

  /// `jpg`, `png`, `webp`, `gif` or `bmp`, from what the file really holds.
  final String extension;
  final Uint8List bytes;

  static const _largest = 20 * 1024 * 1024;

  factory PickedImage.check(Uint8List bytes) {
    if (bytes.length > _largest) {
      throw FormatException(tr.fileThatPictureIsLargerThan20);
    }
    bool starts(List<int> head, [int at = 0]) =>
        bytes.length >= at + head.length &&
        [
          for (var i = 0; i < head.length; i++) bytes[at + i] == head[i],
        ].every((same) => same);
    final extension = starts([0xff, 0xd8, 0xff])
        ? 'jpg'
        : starts([0x89, 0x50, 0x4e, 0x47])
        ? 'png'
        : starts('GIF8'.codeUnits)
        ? 'gif'
        : starts('RIFF'.codeUnits) && starts('WEBP'.codeUnits, 8)
        ? 'webp'
        : starts('BM'.codeUnits)
        ? 'bmp'
        : throw FormatException(tr.fileChooseAJPEGPNGWebPGIF);
    return PickedImage(extension, bytes);
  }
}

/// Lets the person choose a picture. Null when they choose none. Android hands
/// over the picture itself, made a sensible size; Windows gives its path.
Future<PickedImage?> pickImage() async {
  final result = await storageChannel.invokeMethod<Object>('pickImage');
  if (result == null) return null;
  return PickedImage.check(
    result is Uint8List ? result : await File(result as String).readAsBytes(),
  );
}

Future<Directory> appSupportDirectory() async =>
    Directory((await storageChannel.invokeMethod<String>('supportDirectory'))!);

Future<void> saveDeviceSettings(File file, Map<String, dynamic> value) async {
  await file.parent.create(recursive: true);
  final temporary = File('${file.path}.tmp');
  await temporary.writeAsString(jsonEncode(value), flush: true);
  await temporary.rename(file.path);
}
