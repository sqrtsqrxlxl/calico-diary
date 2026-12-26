import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../portable.dart' show describeError, refreshHomeWidget;
import 'document.dart';
import 'storage.dart';
import '../../l10n/l10n.dart';
import '../../weekend/identity.dart' show TaskHint;

class TodoController extends ChangeNotifier {
  TodoDocument document = TodoDocument.parse('');
  TextStore? store;

  /// Told of every change once it is in the file.
  void Function(String before, String after, TaskHint hint, bool undo)? onSaved;
  bool busy = false;
  String? error;
  String? _undoBefore, _undoAfter;
  bool get canUndo => _undoBefore != null;
  bool get preview => store == null;
  Timer? _poll;
  Future<void>? _reload;
  bool _closed = false;

  void _notify() {
    if (!_closed) notifyListeners();
  }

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
      error = describeError(e);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Rereads the file. Runs alongside the UI without claiming [busy], so the
  /// periodic poll never makes an edit bounce; [save] waits for it instead.
  Future<void> refresh() {
    if (busy || store == null) return Future.value();
    return _reload ??= _read().whenComplete(() => _reload = null);
  }

  Future<void> _read() async {
    var changed = false;
    try {
      final source = await store!.read();
      if (_closed) return;
      if (source != document.source) {
        document = TodoDocument.parse(source);
        _undoBefore = null;
        _undoAfter = null;
        changed = true;
      }
      changed = changed || error != null;
      error = null;
    } catch (e) {
      final message = tr.tasksCouldNotReloadTheFile(error: describeError(e));
      changed = error != message;
      error = message;
    } finally {
      if (changed) _notify();
    }
  }

  /// [hint] says what [next] did to the tasks where the text alone cannot.
  Future<bool> save(
    String expected,
    String next, {
    bool undo = false,
    TaskHint hint = const TaskHint(),
  }) async {
    if (busy) return false;
    busy = true;
    final done = Completer<void>();
    _saving = done.future;
    _notify();
    try {
      // Let a reload that is already reading the file land first; if it
      // brought in outside changes the check below rejects this edit.
      await _reload;
      if (document.source != expected) throw const FileChanged();
      if (store != null) await store!.write(expected, next);
      document = TodoDocument.parse(next);
      error = null;
      _undoBefore = undo ? null : expected;
      _undoAfter = undo ? null : next;
      unawaited(refreshHomeWidget());
      if (store != null) onSaved?.call(expected, next, hint, undo);
      return true;
    } catch (e) {
      error = describeError(e);
      return false;
    } finally {
      busy = false;
      done.complete();
      _notify();
    }
  }

  /// Ends when the save that is running does.
  Future<void> _saving = Future.value();

  Future<void> toggle(TodoTask tapped) async {
    var task = tapped;
    if (busy) {
      // Several ticks in a row: each waits its turn, then finds its task again
      // in what the one before it saved.
      while (busy) {
        await _saving;
      }
      final now = document.tasks
          .where(
            (t) =>
                t.line == tapped.line &&
                t.title == tapped.title &&
                t.done == tapped.done,
          )
          .firstOrNull;
      if (_closed || now == null) return;
      task = now;
    }
    if (!task.done && task.waiting) return;
    await save(
      document.source,
      document.toggle(task),
      hint: const TaskHint(sameOrder: true),
    );
  }

  Future<void> undo() async {
    if (_undoBefore != null) await save(_undoAfter!, _undoBefore!, undo: true);
  }

  @override
  void dispose() {
    _closed = true;
    _poll?.cancel();
    super.dispose();
  }
}
