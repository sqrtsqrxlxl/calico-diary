import 'package:flutter_test/flutter_test.dart';
import 'package:kronoblok/apps/plain_tasks/controller.dart';
import 'package:kronoblok/apps/plain_tasks/document.dart';
import 'package:kronoblok/apps/plain_tasks/storage.dart';

class MemoryStore implements TextStore {
  String text = 'List\n[] A\n-> [] B\n';
  @override
  String get name => 'todo.txt';
  @override
  String get location => 'memory';
  @override
  Future<String> read() async => text;
  @override
  Future<void> write(String expected, String next) async {
    if (text != expected) throw const FileChanged();
    text = next;
  }
}

void main() {
  test('checkbox writes through, unlocks child and supports undo', () async {
    final store = MemoryStore();
    final model = TodoController()
      ..store = store
      ..document = TodoDocument.parse(store.text);
    await model.toggle(model.document.tasks.first);
    expect(store.text, contains('[x] A'));
    expect(model.document.tasks.last.waiting, false);
    await model.undo();
    expect(store.text, contains('[] A'));
    expect(model.document.tasks.last.waiting, true);
    model.dispose();
  });

  test(
    'external changes reject stale checkbox and stale editor, then reload',
    () async {
      final store = MemoryStore();
      final model = TodoController()
        ..store = store
        ..document = TodoDocument.parse(store.text);
      final old = model.document.source;
      store.text += '# another device\n';
      await model.toggle(model.document.tasks.first);
      expect(model.error, contains('changed outside'));
      expect(store.text, endsWith('# another device\n'));
      await model.refresh();
      expect(await model.save(old, 'stale replacement'), false);
      expect(store.text, endsWith('# another device\n'));
      model.dispose();
    },
  );
}
