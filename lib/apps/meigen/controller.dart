import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../../calendar.dart';
import '../../document_controller.dart';
import '../../model.dart' show newId;
import '../../portable.dart';
import 'model.dart';
import '../../l10n/l10n.dart';

class MeigenController extends DocumentController<MeigenDocument> {
  MeigenController(
    DataFile file, {
    this.clock = const LocalClock(),
    this.aheadFile,
  }) : super(file, const MeigenDocument());
  final LocalClock clock;

  /// Where this device notes when it first saw a line dated ahead of its
  /// clock. It is not in the data folder, because clocks differ.
  final File? aheadFile;
  final Map<String, DateTime> _ahead = {};

  /// Said when a sync conflict copy could not be read and was left alone.
  String? skipped;

  @override
  Future<void> initialize({bool createIfMissing = true}) async {
    try {
      if (aheadFile != null && await aheadFile!.exists()) {
        final saved = jsonDecode(await aheadFile!.readAsString()) as Map;
        for (final MapEntry(:key, :value) in saved.entries) {
          _ahead[key as String] = DateTime.fromMillisecondsSinceEpoch(
            value as int,
            isUtc: true,
          );
        }
      }
    } catch (_) {
      // Without the notes, the hour is counted from now.
    }
    await super.initialize(createIfMissing: createIfMissing);
  }

  DateTime? _unlocks(MeigenDocument doc) {
    final now = clock.now().toUtc();
    var changed = false;
    for (final line in doc.lines) {
      if (line.at.difference(now) < cooldown) continue;
      final seen = _ahead[line.id];
      // Seen in the future means that the clock has been set back again.
      if (seen == null || seen.isAfter(now)) {
        _ahead[line.id] = now;
        changed = true;
      }
    }
    if (changed && aheadFile != null) {
      unawaited(
        saveDeviceSettings(aheadFile!, {
          for (final MapEntry(:key, :value) in _ahead.entries)
            key: value.millisecondsSinceEpoch,
        }).catchError((Object _) {}),
      );
    }
    return doc.unlocksAt(now, _ahead);
  }

  /// When the next line may be saved; null before the first.
  DateTime? get unlocksAt => _unlocks(document);

  bool _eligible(MeigenDocument doc) =>
      !(_unlocks(doc)?.isAfter(clock.now()) ?? false);

  @override
  MeigenDocument decode(String source) => MeigenDocument.decode(source);
  @override
  String encode(MeigenDocument document) => document.encode();
  @override
  String get missingMessage => tr.meigenYourMeigenFileIsMissing;
  @override
  void saved() => unawaited(refreshHomeWidget());

  bool get eligible => _eligible(document);

  /// Two devices that each saved a line while apart leave a second copy of the
  /// file, named by Syncthing. Its lines are brought into this one, and only
  /// then is the copy removed. A copy that is damaged or cannot be read stays
  /// where it is, and does not keep Meigen from opening.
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
    String? unread;
    for (final entry in await file.directory.list(folder)) {
      if (entry.isDirectory || !entry.name.startsWith('$stem.sync-conflict-')) {
        continue;
      }
      final String? source;
      try {
        source = await file.directory.read(entry.path);
      } catch (_) {
        unread = entry.name;
        continue;
      }
      if (source == null) continue;
      // A file that was cut off while being written can be filled with these.
      if (source.contains('\u0000')) {
        unread = entry.name;
        continue;
      }
      merged = merged.merge(MeigenDocument.decode(source));
      copies.add(entry.path);
    }
    skipped = unread == null ? null : tr.meigenCopySkipped(name: unread);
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
      if (!_eligible(doc)) {
        throw LineRefused(tr.meigenALineWasSavedLessThan);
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
        throw LineRefused(tr.meigenThisLineWasDeleted);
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
