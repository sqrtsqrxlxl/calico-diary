import '../../calendar.dart';
import '../../document_controller.dart';
import '../../model.dart' show newId;
import '../../portable.dart';
import 'decimal.dart';
import 'model.dart';
import '../../l10n/l10n.dart';

class TallyController extends DocumentController<TallyDocument> {
  TallyController(DataFile file, {this.clock = const LocalClock()})
    : super(file, const TallyDocument());
  final LocalClock clock;

  @override
  TallyDocument decode(String source) => TallyDocument.decode(source);
  @override
  String encode(TallyDocument document) => document.encode();
  @override
  String get missingMessage => tr.tallyYourTallyFileIsMissing;

  Edit<TallyDocument> _on(String id, Counter Function(Counter) change) =>
      (doc) {
        final counter = doc.find(id);
        return counter == null ? doc : doc.put(change(counter));
      };

  /// Adds [counter] or saves its edited name, unit and step. The history stays
  /// as the file has it, so a new step only affects later taps.
  Future<void> save(Counter counter) {
    final previous = document.find(counter.id);
    return previous == null
        ? apply(
            (doc) => doc.put(counter),
            inverse: (doc) => doc.without(counter.id),
          )
        : apply(
            _on(counter.id, (now) => counter.copyWith(changes: now.changes)),
            inverse: _on(
              counter.id,
              (now) => previous.copyWith(changes: now.changes),
            ),
          );
  }

  Future<void> remove(String id) {
    final previous = document.find(id);
    if (previous == null) return Future.value();
    return apply((doc) => doc.without(id), inverse: (doc) => doc.put(previous));
  }

  Edit<TallyDocument> _with(String id, TallyChange change) => _on(
    id,
    (now) => now.copyWith(
      changes: [
        for (final existing in now.changes)
          if (existing.id == change.id) change else existing,
        if (!now.changes.any((c) => c.id == change.id)) change,
      ],
    ),
  );

  Edit<TallyDocument> _without(String id, String changeId) => _on(
    id,
    (now) => now.copyWith(
      changes: now.changes.where((c) => c.id != changeId).toList(),
    ),
  );

  /// Adds a signed [amount] to the counter now.
  Future<void> add(String id, Decimal amount) {
    final now = clock.now().toUtc();
    final change = TallyChange(
      id: newId(),
      at: now,
      amount: amount,
      offset: clock.offsetAt(now),
    );
    return apply(_with(id, change), inverse: _without(id, change.id));
  }

  /// Saves a corrected [amount], and a new time if [wall] is given: the date
  /// and time on the clock where the change was made.
  Future<void> correct(
    String id,
    TallyChange change, {
    required Decimal amount,
    DateTime? wall,
  }) {
    var at = change.at, offset = change.offset;
    if (wall != null) {
      final face = DateTime.utc(
        wall.year,
        wall.month,
        wall.day,
        wall.hour,
        wall.minute,
        wall.second,
        wall.millisecond,
      );
      if (offset == null || offset == clock.offsetAt(change.at)) {
        // Made on this clock, which may be on summer time on the new date.
        at = clock.instantOf(face);
        offset = clock.offsetAt(at);
      } else {
        at = face.subtract(Duration(minutes: offset));
      }
    }
    if (at.isAfter(clock.now())) {
      throw FormatException(tr.daymarkThatTimeIsStillToCome);
    }
    return apply(
      _with(
        id,
        TallyChange(
          id: change.id,
          at: at.toUtc(),
          amount: amount,
          offset: offset,
          extra: change.extra,
        ),
      ),
      inverse: _with(id, change),
    );
  }

  Future<void> removeChange(String id, TallyChange change) =>
      apply(_without(id, change.id), inverse: _with(id, change));
}
