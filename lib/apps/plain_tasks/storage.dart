import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';

class FileChanged implements Exception {
  const FileChanged();
  @override
  String toString() =>
      'The file changed outside the app. Reload it before making this change.';
}

abstract class TextStore {
  String get name;
  String get location;
  Future<String> read();
  Future<void> write(String expected, String next);
}

class LocalTextStore implements TextStore {
  LocalTextStore(this.location, {this.recoveryDirectory});
  final String? recoveryDirectory;
  @override
  final String location;
  @override
  String get name => location.split(RegExp(r'[/\\]')).last;
  @override
  Future<String> read() async {
    final bytes = await File(location).readAsBytes();
    final bom =
        bytes.length >= 3 &&
        bytes[0] == 239 &&
        bytes[1] == 187 &&
        bytes[2] == 191;
    return '${bom ? '\uFEFF' : ''}${utf8.decode(bytes)}';
  }

  @override
  Future<void> write(String expected, String next) async {
    if (await read() != expected) throw const FileChanged();
    // Windows does not offer a portable Dart compare-and-swap. Keep recovery data
    // outside the synced folder and check again immediately before writing.
    final recovery = File(
      '${recoveryDirectory ?? await settingsDirectory()}/recovery.txt',
    );
    await recovery.writeAsBytes(utf8.encode(expected), flush: true);
    final temporary = File(
      '$location.plaintasks-${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await temporary.writeAsBytes(utf8.encode(next), flush: true);
      if (await read() != expected) throw const FileChanged();
      await temporary.rename(location);
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
  }
}

class AndroidTextStore implements TextStore {
  AndroidTextStore(this.location, this.name);
  @override
  final String location, name;
  @override
  Future<String> read() async =>
      (await native.invokeMethod<String>('read', {'uri': location}))!;
  @override
  Future<void> write(String expected, String next) async {
    try {
      await native.invokeMethod('write', {
        'uri': location,
        'expected': expected,
        'text': next,
      });
    } on PlatformException catch (e) {
      if (e.code == 'CONFLICT') throw const FileChanged();
      rethrow;
    }
  }
}

const native = MethodChannel('studio.plaintasks/files');
Future<String> settingsDirectory() async {
  final path = Platform.isAndroid
      ? (await native.invokeMethod<String>('settingsDirectory'))!
      : '${Platform.environment['APPDATA'] ?? Directory.systemTemp.path}/Plain Tasks';
  await Directory(path).create(recursive: true);
  return path;
}

Future<void> rememberStore(TextStore store) async {
  await File(
    '${await settingsDirectory()}/settings.json',
  ).writeAsString(jsonEncode({'location': store.location, 'name': store.name}));
}

Future<TextStore?> restoreStore() async {
  final settings = File('${await settingsDirectory()}/settings.json');
  if (!await settings.exists()) return null;
  final data =
      jsonDecode(await settings.readAsString()) as Map<String, dynamic>;
  return Platform.isAndroid
      ? AndroidTextStore(data['location'], data['name'])
      : LocalTextStore(data['location']);
}

Future<TextStore?> pickStore({bool create = false, String initial = ''}) async {
  final result = await native.invokeMapMethod<String, dynamic>(
    create ? 'create' : 'open',
    {'text': initial},
  );
  if (result == null) return null;
  return Platform.isAndroid
      ? AndroidTextStore(result['location'], result['name'])
      : LocalTextStore(result['location']);
}
