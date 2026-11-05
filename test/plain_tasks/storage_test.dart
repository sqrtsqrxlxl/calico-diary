import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/storage.dart';

void main() {
  late Directory temporary;
  late File file;
  late LocalTextStore store;
  setUp(() async {
    temporary = await Directory.systemTemp.createTemp('plain-tasks-test-');
    file = File('${temporary.path}/todo.txt');
    store = LocalTextStore(file.path, recoveryDirectory: temporary.path);
  });
  tearDown(() async {
    final path = await temporary.resolveSymbolicLinks();
    final root = await Directory.systemTemp.resolveSymbolicLinks();
    if (!path.startsWith('$root${Platform.pathSeparator}') ||
        !path.contains('plain-tasks-test-')) {
      throw StateError('Unsafe cleanup path');
    }
    await Directory(path).delete(recursive: true);
  });

  test(
    'replace existing file, preserve UTF-8 BOM and keep recovery text',
    () async {
      const before = '\uFEFFList\r\n[] 买茶 🫖\r\n# keep\r\n';
      final after = before.replaceFirst('[]', '[x]');
      await file.writeAsBytes(utf8.encode(before));
      expect(await store.read(), before);
      await store.write(before, after);
      expect(await file.readAsBytes(), utf8.encode(after));
      expect(
        await File('${temporary.path}/recovery.txt').readAsBytes(),
        utf8.encode(before),
      );
      expect(await temporary.list().length, 2);
    },
  );

  test(
    'external edit and removed file are not overwritten or recreated',
    () async {
      await file.writeAsString('new text');
      await expectLater(
        store.write('old text', 'replacement'),
        throwsA(isA<FileChanged>()),
      );
      expect(await file.readAsString(), 'new text');
      await file.delete();
      await expectLater(
        store.write('old text', 'replacement'),
        throwsA(isA<FileSystemException>()),
      );
      expect(await file.exists(), false);
    },
  );

  test('invalid UTF-8 is rejected rather than silently changed', () async {
    await file.writeAsBytes([255, 254, 1]);
    await expectLater(store.read(), throwsFormatException);
  });
}
