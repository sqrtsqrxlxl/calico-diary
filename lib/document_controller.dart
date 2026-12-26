import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'portable.dart';

/// Turns one version of a document into the next.
typedef Edit<D> = D Function(D document);

class _Waiting<D> {
  _Waiting(this.edit, this.inverse);
  final Edit<D> edit;

  /// Takes this one edit back, whatever else has changed since. Null when it
  /// cannot be undone.
  final Edit<D>? inverse;
  final done = Completer<void>();
}

/// One app's file: reads it, applies edits to it and notices outside changes.
///
/// Every edit is applied to what the file holds at that moment, so a change
/// that synced in a second ago is kept rather than refused or overwritten.
/// Edits made while a save is running are saved together in the next one.
abstract class DocumentController<D> extends ChangeNotifier {
  DocumentController(this.file, D empty) : _document = empty, _empty = empty;
  final DataFile file;
  final D _empty;
  D _document;
  D get document => _document;

  String? error;
  bool busy = false;
  bool _closed = false;
  bool get closed => _closed;
  String? _source;
  Future<void> _queue = Future.value();
  final List<_Waiting<D>> _waiting = [];
  final List<Edit<D>> _undo = [];
  bool get canUndo => _undo.isNotEmpty;

  /// Reads a file's contents; throws a [FormatException] rather than guess.
  D decode(String source);
  String encode(D document);

  /// Said when a file that was opened before is no longer there.
  String get missingMessage;

  /// Brings in anything besides the main file, such as sync conflict copies.
  Future<D> reconcile(D loaded) async => loaded;

  /// Called once an edit is safely in the file.
  void saved() {}

  Future<T> serial<T>(Future<T> Function() action) {
    final future = _queue.then((_) async {
      busy = true;
      try {
        final result = await action();
        error = null;
        return result;
      } catch (e) {
        error = describeError(e);
        rethrow;
      } finally {
        busy = false;
        if (!_closed) notifyListeners();
      }
    });
    _queue = future.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return future;
  }

  Future<void> _load() async {
    final source = await file.read();
    if (source == null) throw FileSystemException(missingMessage);
    if (source != _source) {
      _document = decode(source);
      _source = source;
    }
    _document = await reconcile(_document);
  }

  Future<void> initialize({bool createIfMissing = true}) => serial(() async {
    if (createIfMissing && await file.read() == null) {
      await file.write(encode(_empty), expected: null);
    }
    await _load();
  });

  Future<void> refresh() => serial(_load);

  /// Saves [next] over the version of the file read last.
  @protected
  Future<void> store(D next) async {
    final encoded = encode(next);
    final checked = decode(encoded);
    await file.write(encoded, expected: _source);
    _document = checked;
    _source = encoded;
    saved();
  }

  /// Applies [edit] and saves. An edit that throws is left out and reported to
  /// its caller; the others waiting with it are still saved.
  Future<void> apply(Edit<D> edit, {Edit<D>? inverse}) {
    final entry = _Waiting(edit, inverse);
    _waiting.add(entry);
    unawaited(serial(_flush).catchError((Object _) {}));
    return entry.done.future;
  }

  Future<void> _flush() async {
    if (_waiting.isEmpty) return;
    final batch = List.of(_waiting);
    _waiting.clear();
    final accepted = <_Waiting<D>>[];
    try {
      await _load();
      var next = _document;
      for (final entry in batch) {
        try {
          next = entry.edit(next);
          accepted.add(entry);
        } catch (e, stack) {
          entry.done.completeError(e, stack);
        }
      }
      if (accepted.isEmpty) return;
      await store(next);
    } catch (e, stack) {
      for (final entry in batch) {
        if (!entry.done.isCompleted) entry.done.completeError(e, stack);
      }
      rethrow;
    }
    for (final entry in accepted) {
      if (entry.inverse case final inverse?) _undo.add(inverse);
      entry.done.complete();
    }
    if (_undo.length > 30) _undo.removeRange(0, _undo.length - 30);
  }

  /// Takes back the latest edit made here in this session.
  Future<void> undo() async {
    if (_undo.isEmpty) return;
    final inverse = _undo.removeLast();
    try {
      await apply(inverse);
    } catch (_) {
      _undo.add(inverse);
      rethrow;
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
