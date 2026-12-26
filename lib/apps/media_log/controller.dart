import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../../portable.dart';
import 'model.dart';
import '../../l10n/l10n.dart';

class MediaController extends ChangeNotifier {
  MediaController(this.file);
  final DataFile file;

  /// Told of every change once it is in the file.
  void Function(String before, String after, bool undo)? onSaved;
  MediaDocument document = MediaDocument.empty();
  String? error;
  bool busy = false;
  String? _source;
  MediaDocument? _undo;
  bool _closed = false;
  Future<void> _queue = Future.value();
  bool get canUndo => _undo != null;

  Future<T> _serial<T>(Future<T> Function() action) {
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

  Future<void> initialize({bool createIfMissing = true}) => _serial(() async {
    var source = await file.read();
    if (source == null) {
      if (!createIfMissing) {
        throw FileSystemException(tr.mediaYourMochaListDatabaseIsMissing);
      }
      source = MediaDocument.empty().encode();
      await file.write(source, expected: null);
    }
    document = MediaDocument.decode(source);
    _source = source;
  });
  Future<void> refresh() => _serial(() async {
    final source = await file.read();
    if (source == null) {
      throw FileSystemException(tr.mediaYourMochaListDatabaseIsMissing);
    }
    if (source == _source) return;
    final next = MediaDocument.decode(source);
    document = next;
    _source = source;
    _undo = null;
  });
  Future<void> _commit(MediaDocument next, {bool undo = false}) async {
    if (_source == null) throw StateError(tr.mediaOpenAMochaListDatabaseFirst);
    final encoded = next.encode();
    final checked = MediaDocument.decode(encoded);
    final before = _source!;
    await file.write(encoded, expected: before);
    _undo = undo ? null : document;
    document = checked;
    _source = encoded;
    unawaited(refreshHomeWidget());
    onSaved?.call(before, encoded, undo);
  }

  Future<void> saveEntry(MediaEntry entry) => _serial(() async {
    await _commit(
      document.copyWith(
        entries: [
          for (final existing in document.entries)
            if (existing.id != entry.id) existing,
          entry,
        ],
      ),
    );
  });
  Future<void> removeEntry(String id) => _serial(
    () => _commit(
      document.copyWith(
        entries: document.entries.where((entry) => entry.id != id).toList(),
      ),
    ),
  );
  Future<void> saveTag(MediaTag tag) => _serial(
    () => _commit(
      document.copyWith(
        tags: [
          for (final existing in document.tags)
            if (existing.id == tag.id) tag else existing,
          if (!document.tags.any((existing) => existing.id == tag.id)) tag,
        ],
      ),
    ),
  );
  Future<void> undo() => _serial(() async {
    if (_undo != null) await _commit(_undo!, undo: true);
  });
  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
