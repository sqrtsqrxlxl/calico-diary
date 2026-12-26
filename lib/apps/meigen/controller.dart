import 'dart:async';
import '../../calendar.dart';
import '../../document_controller.dart';
import '../../model.dart' show newId;
import '../../portable.dart';
import 'model.dart';

class MeigenController extends DocumentController<MeigenDocument> {
  MeigenController(DataFile file, {this.clock = const LocalClock()})
    : super(file, const MeigenDocument());
  final LocalClock clock;

  @override
  MeigenDocument decode(String source) => MeigenDocument.decode(source);
  @override
  String encode(MeigenDocument document) => document.encode();
  @override
  String get missingMessage => 'Your Meigen file is missing.';
  @override
  void saved() => unawaited(refreshHomeWidget());

  bool get eligible => document.eligible(clock.now());

  /// Two devices that each saved a line while apart leave a second copy of the
  /// file, named by Syncthing. Its lines are brought into this one, and only
  /// then is the copy removed.
  @override
  Future<MeigenDocument> reconcile(MeigenDocument loaded) async {
    final slash = file.path.lastIndexOf('/');
    final folder = slash < 0 ? '' : file.path.substring(0, slash);
    final name = file.path.substring(slash + 1);
    final stem = name.contains('.')
        ? name.substring(0, name.lastIndexOf('.'))
        : name;
    var merged = loaded;
    final copies = <String>[];
    for (final entry in await file.directory.list(folder)) {
      if (entry.isDirectory || !entry.name.startsWith('$stem.sync-conflict-')) {
        continue;
      }
      final source = await file.directory.read(entry.path);
      if (source == null) continue;
      merged = merged.merge(MeigenDocument.decode(source));
      copies.add(entry.path);
    }
    if (copies.isEmpty) return loaded;
    if (merged.encode() != loaded.encode()) {
      await store(merged);
      merged = document;
    }
    for (final copy in copies) {
      try {
        await file.directory.remove(copy);
      } catch (_) {
        // Merging it again next time changes nothing.
      }
    }
    return merged;
  }

  /// Saves one line, unless one was saved within the last hour in anything
  /// this device knows of by the time it is written.
  Future<MeigenLine> submit(
    String typed, [
    LineStyle style = const LineStyle(),
  ]) async {
    final text = cleanLine(typed);
    late MeigenLine line;
    await apply((doc) {
      final now = clock.now();
      if (!doc.eligible(now)) {
        throw const LineRefused(
          'A line was saved less than an hour ago. Yours is still here.',
        );
      }
      final written = writtenStamp(now, clock.local(now));
      line = MeigenLine(
        id: newId(),
        at: DateTime.parse(written),
        written: written,
        text: text,
        style: style,
      );
      return doc.put(line);
    });
    return line;
  }

  Future<void> correct(String id, String typed, [LineStyle? style]) async {
    final text = cleanLine(typed);
    await apply((doc) {
      final line = doc.find(id);
      if (line == null || line.deleted) {
        throw const LineRefused('This line was deleted.');
      }
      final look = style ?? line.style;
      return line.text == text && line.style.encode() == look.encode()
          ? doc
          : doc.put(line.corrected(text, look, clock.now()));
    });
  }

  Future<void> remove(String id) => apply((doc) {
    final line = doc.find(id);
    return line == null || line.deleted
        ? doc
        : doc.put(line.asDeleted(clock.now()));
  });
}
