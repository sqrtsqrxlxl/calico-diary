import 'dart:async';
import 'dart:typed_data';
import '../../calendar.dart';
import '../../document_controller.dart';
import '../../model.dart' show newId;
import '../../portable.dart';
import 'model.dart';
import '../../l10n/l10n.dart';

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
  String get missingMessage => tr.daymarkYourDaymarkFileIsMissing;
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

  Future<void> setUnit(CountUnit unit) => apply((doc) => doc.withUnit(unit));

  /// The day of the last time, as [entry] would have it from its records.
  DateTime? _lastDay(Daymark entry) =>
      entry.latest == null ? null : dayOf(entry.latest!.wall(clock));

  /// Puts [records] in place. A date that was the last time follows them; one
  /// chosen for something still to come stays.
  Daymark _withRecords(Daymark entry, List<Occurrence> records) {
    final before = _lastDay(entry), date = entry.date;
    final next = entry.copyWith(records: records);
    final follows =
        date == null ||
        // The day may differ by one after travelling.
        (before != null && daysBetween(date, before).abs() <= 1);
    return follows ? next.copyWith(date: () => _lastDay(next)) : next;
  }

  /// Adds [entry] or saves its edited details. Its records are left as the
  /// file has them, except that a date chosen for something resettable, if it
  /// is not still to come, is when it was last done.
  Future<void> save(Daymark entry) {
    final previous = document.find(entry.id);
    if (previous?.image != null && previous!.image != entry.image) {
      _dropped.add(previous.image!);
    }
    final today = clock.today(), date = entry.date;
    Occurrence? added, moved;
    if (entry.resettable && date != null && !date.isAfter(today)) {
      final wasDone = previous != null && previous.resettable;
      final last = (previous ?? entry).latest;
      final lastDay = _lastDay(previous ?? entry);
      if (wasDone ? date != previous.day(clock) : date != lastDay) {
        final at = (date == today ? clock.now() : clock.startOf(date, 12))
            .toUtc();
        added = Occurrence(
          id: newId(),
          at: at,
          timed: date == today,
          offset: clock.offsetAt(at),
        );
        // Another date for the last time, rather than one more time.
        if (wasDone && previous.day(clock) == lastDay) moved = last;
      }
    }
    List<Occurrence> swap(
      List<Occurrence> records,
      Occurrence? out,
      Occurrence? back,
    ) => [
      for (final record in records)
        if (record.id != out?.id && record.id != back?.id) record,
      ?back,
    ];
    if (previous == null) {
      final next = entry.copyWith(records: swap(entry.records, null, added));
      return apply(
        (doc) => doc.put(next),
        inverse: (doc) => doc.withEntries(
          doc.entries.where((e) => e.id != entry.id).toList(),
        ),
      );
    }
    return apply(
      _on(
        entry.id,
        (now) => entry.copyWith(records: swap(now.records, moved, added)),
      ),
      inverse: _on(
        entry.id,
        (now) => previous.copyWith(records: swap(now.records, added, moved)),
      ),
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

  /// Starts [id] over from now, because it was just done. A second tap within
  /// a second of the first is the same tap; returns whether this one counted.
  Future<bool> reset(String id) async {
    final at = clock.now().toUtc();
    final record = Occurrence(id: newId(), at: at, offset: clock.offsetAt(at));
    // As it is when this reset is applied: another may still be on its way.
    DateTime? date;
    try {
      await apply(
        _on(id, (now) {
          final last = now.latest;
          if (last != null &&
              record.at.difference(last.at).abs() <
                  const Duration(seconds: 1)) {
            throw const _SameTap();
          }
          date = now.date;
          return now.copyWith(
            records: [...now.records, record],
            date: () => dayOf(record.wall(clock)),
          );
        }),
        inverse: _on(
          id,
          (now) => now.copyWith(
            records: now.records.where((r) => r.id != record.id).toList(),
            date: () => date,
          ),
        ),
      );
      return true;
    } on _SameTap {
      return false;
    }
  }

  Edit<DaymarkDocument> _without(String id, String recordId) => _on(
    id,
    (now) =>
        _withRecords(now, now.records.where((r) => r.id != recordId).toList()),
  );

  Edit<DaymarkDocument> _with(String id, Occurrence record) => _on(
    id,
    (now) => _withRecords(now, [
      for (final existing in now.records)
        if (existing.id == record.id) record else existing,
      if (!now.records.any((r) => r.id == record.id)) record,
    ]),
  );

  /// Moves [record] to [at], as the clocks [offset] minutes ahead of UTC show
  /// it, or else the ones here.
  Future<void> correctRecord(
    String id,
    Occurrence record,
    DateTime at, {
    int? offset,
  }) {
    if (at.isAfter(clock.now())) {
      throw FormatException(tr.daymarkThatTimeIsStillToCome);
    }
    offset ??= clock.offsetAt(at);
    final old = record.wall(clock);
    final wall = at.toUtc().add(Duration(minutes: offset));
    final corrected = Occurrence(
      id: record.id,
      at: at.toUtc(),
      timed: record.timed || old.hour != wall.hour || old.minute != wall.minute,
      offset: offset,
      extra: record.extra,
    );
    return apply(_with(id, corrected), inverse: _with(id, record));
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
