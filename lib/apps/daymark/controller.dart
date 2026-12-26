import 'dart:async';
import 'dart:typed_data';
import '../../calendar.dart';
import '../../document_controller.dart';
import '../../model.dart' show newId;
import '../../portable.dart';
import 'model.dart';

class _SameTap implements Exception {
  const _SameTap();
}

class DaymarkController extends DocumentController<DaymarkDocument> {
  DaymarkController(DataFile file, {this.clock = const LocalClock()})
    : super(file, const DaymarkDocument());
  final LocalClock clock;
  final Map<String, Future<Uint8List?>> _images = {};

  /// Pictures dropped here in this session. They go once nothing can bring
  /// them back, which is when Daymark is left.
  final Set<String> _dropped = {};

  @override
  DaymarkDocument decode(String source) => DaymarkDocument.decode(source);
  @override
  String encode(DaymarkDocument document) => document.encode();
  @override
  String get missingMessage => 'Your Daymark file is missing.';
  @override
  void saved() => unawaited(refreshHomeWidget());

  List<Daymark> active() {
    final today = clock.today();
    return document.entries.where((e) => !e.isArchived(today)).toList();
  }

  List<Daymark> archive() {
    final today = clock.today();
    return document.entries.where((e) => e.isArchived(today)).toList();
  }

  /// Applies [change] to one entry as it is in the file now. An entry deleted
  /// on another device meanwhile stays deleted.
  Edit<DaymarkDocument> _on(String id, Daymark Function(Daymark) change) =>
      (doc) {
        final entry = doc.find(id);
        return entry == null ? doc : doc.put(change(entry));
      };

  /// Adds [entry] or saves its edited details. Its records are left as the
  /// file has them: they are changed only by the methods below.
  Future<void> save(Daymark entry) {
    final previous = document.find(entry.id);
    if (previous?.image != null && previous!.image != entry.image) {
      _dropped.add(previous.image!);
    }
    if (previous == null) {
      return apply(
        (doc) => doc.put(entry),
        inverse: (doc) => doc.withEntries(
          doc.entries.where((e) => e.id != entry.id).toList(),
        ),
      );
    }
    return apply(
      _on(entry.id, (now) => entry.copyWith(records: now.records)),
      inverse: _on(entry.id, (now) => previous.copyWith(records: now.records)),
    );
  }

  Future<void> remove(String id) {
    final previous = document.find(id);
    if (previous == null) return Future.value();
    if (previous.image != null) _dropped.add(previous.image!);
    return apply(
      (doc) => doc.withEntries(doc.entries.where((e) => e.id != id).toList()),
      inverse: (doc) => doc.put(previous),
    );
  }

  Future<void> setArchived(String id, bool archived) {
    final previous = document.find(id);
    if (previous == null) return Future.value();
    final today = clock.today();
    return apply(
      _on(
        id,
        (now) => archived ? now.copyWith(archived: true) : now.restored(today),
      ),
      inverse: _on(
        id,
        (now) => now.copyWith(
          archived: previous.archived,
          afterwards: previous.afterwards,
        ),
      ),
    );
  }

  /// Records that [id] was done just now. A second tap within a second of the
  /// first is the same tap, not another occurrence; returns whether this one
  /// was recorded.
  Future<bool> record(String id) async {
    final record = Occurrence(id: newId(), at: clock.now().toUtc());
    try {
      await apply(
        _on(id, (now) {
          final last = now.latest;
          if (last != null &&
              record.at.difference(last.at).abs() <
                  const Duration(seconds: 1)) {
            throw const _SameTap();
          }
          return now.copyWith(records: [...now.records, record]);
        }),
        inverse: _without(id, record.id),
      );
      return true;
    } on _SameTap {
      return false;
    }
  }

  Edit<DaymarkDocument> _without(String id, String recordId) => _on(
    id,
    (now) => now.copyWith(
      records: now.records.where((r) => r.id != recordId).toList(),
    ),
  );

  Edit<DaymarkDocument> _with(String id, Occurrence record) => _on(
    id,
    (now) => now.copyWith(
      records: [
        for (final existing in now.records)
          if (existing.id == record.id) record else existing,
        if (!now.records.any((r) => r.id == record.id)) record,
      ],
    ),
  );

  Future<void> correctRecord(String id, Occurrence record, DateTime at) {
    if (at.isAfter(clock.now())) {
      throw const FormatException('That time is still to come.');
    }
    return apply(
      _with(id, Occurrence(id: record.id, at: at.toUtc(), extra: record.extra)),
      inverse: _with(id, record),
    );
  }

  Future<void> removeRecord(String id, Occurrence record) =>
      apply(_without(id, record.id), inverse: _with(id, record));

  String _imagePath(String image) {
    final slash = file.path.lastIndexOf('/');
    return '${slash < 0 ? '' : file.path.substring(0, slash + 1)}$image';
  }

  /// A picture's bytes, or null when it is missing or cannot be read.
  Future<Uint8List?> image(String image) =>
      _images[image] ??= _readImage(image);

  Future<Uint8List?> _readImage(String image) async {
    Uint8List? bytes;
    try {
      bytes = await file.directory.readBytes(_imagePath(image));
    } catch (_) {
      // Shown as its colour instead.
    }
    // Looked for again on the next refresh: it may still be syncing.
    if (bytes == null) unawaited(Future(() => _images.remove(image)));
    return bytes;
  }

  /// Copies a chosen picture into the data folder and returns its path beside
  /// the Daymark file.
  Future<String> importImage(PickedImage picked) async {
    final image = 'images/${newId()}.${picked.extension}';
    await file.directory.writeBytes(_imagePath(image), picked.bytes);
    _images[image] = Future.value(picked.bytes);
    // Until an entry is saved with it.
    _dropped.add(image);
    return image;
  }

  /// Deletes pictures dropped in this session that no entry uses any more.
  /// Called on the way out, when nothing can be undone into needing them.
  Future<void> tidyImages() => serial(() async {
    if (_dropped.isEmpty) return;
    final source = await file.read();
    if (source == null) return;
    final used = {
      for (final entry in DaymarkDocument.decode(source).entries) entry.image,
    };
    for (final image in _dropped.difference(used)) {
      await file.directory.remove(_imagePath(image));
    }
    _dropped.clear();
  });
}
