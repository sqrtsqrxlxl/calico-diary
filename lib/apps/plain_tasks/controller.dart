import 'dart:async';
import 'package:flutter/foundation.dart';
import 'document.dart';
import 'storage.dart';

class TodoController extends ChangeNotifier {
  TodoDocument document = TodoDocument.parse('');
  TextStore? store;
  bool busy = false;
  String? error;
  String? _undoBefore, _undoAfter;
  bool get canUndo => _undoBefore != null;
  bool get preview => store == null;
  Timer? _poll;

  void loadPreview(String source) {
    document = TodoDocument.parse(source);
    notifyListeners();
  }

  Future<void> connect(TextStore next, {bool remember = true}) async {
    if (busy) return;
    busy = true;
    notifyListeners();
    try {
      final source = await next.read();
      if (remember) await rememberStore(next);
      store = next;
      document = TodoDocument.parse(source);
      error = null;
      _undoBefore = null;
      _undoAfter = null;
      _poll ??= Timer.periodic(const Duration(seconds: 3), (_) => refresh());
    } catch (e) {
      error = e.toString();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    if (busy || store == null) return;
    busy = true;
    var changed = false;
    try {
      final source = await store!.read();
      if (source != document.source) {
        document = TodoDocument.parse(source);
        _undoBefore = null;
        _undoAfter = null;
        changed = true;
      }
      changed = changed || error != null;
      error = null;
    } catch (e) {
      final message = 'Cannot reload the file: $e';
      changed = error != message;
      error = message;
    } finally {
      busy = false;
      if (changed) notifyListeners();
    }
  }

  Future<bool> save(String expected, String next, {bool undo = false}) async {
    if (busy) return false;
    busy = true;
    notifyListeners();
    try {
      if (document.source != expected) throw const FileChanged();
      if (store != null) await store!.write(expected, next);
      document = TodoDocument.parse(next);
      error = null;
      _undoBefore = undo ? null : expected;
      _undoAfter = undo ? null : next;
      return true;
    } catch (e) {
      error = e.toString();
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> toggle(TodoTask task) async {
    if (!task.done && task.waiting) return;
    await save(document.source, document.toggle(task));
  }

  Future<void> undo() async {
    if (_undoBefore != null) await save(_undoAfter!, _undoBefore!, undo: true);
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
