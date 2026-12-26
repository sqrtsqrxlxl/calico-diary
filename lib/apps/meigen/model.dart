import '../../calendar.dart';
import '../../l10n/l10n.dart';

/// How long one saved line holds back the next.
const cooldown = Duration(minutes: 60);

/// How a line looks, apart from its words. All of it is optional.
class LineStyle {
  const LineStyle({this.emoji = '', this.color, this.pattern});
  final String emoji;
  final int? color;

  /// A name from `patterns`. One this version does not know is kept.
  final String? pattern;

  static final _field = RegExp(r' (emoji|color|pattern)=(\S+)');

  factory LineStyle.parse(String source) {
    final fields = {
      for (final match in _field.allMatches(source)) match[1]!: match[2]!,
    };
    final hex = fields['color'];
    return LineStyle(
      emoji: fields['emoji'] ?? '',
      color: hex != null && RegExp(r'^#[a-f0-9]{6}$').hasMatch(hex)
          ? 0xff000000 | int.parse(hex.substring(1), radix: 16)
          : null,
      pattern: fields['pattern'],
    );
  }

  String encode() => [
    if (emoji.trim().isNotEmpty)
      ' emoji=${emoji.replaceAll(RegExp(r'\s'), '')}',
    if (color != null)
      ' color=#${(color! & 0xffffff).toRadixString(16).padLeft(6, '0')}',
    if (pattern != null) ' pattern=$pattern',
  ].join();
}

/// One saved line. A deleted one keeps its ID and time but not its words, so
/// that deleting neither frees the next line early nor comes undone when an
/// older copy of the file syncs in.
class MeigenLine {
  const MeigenLine({
    required this.id,
    required this.at,
    required this.written,
    this.text = '',
    this.edited,
    this.deleted = false,
    this.style = const LineStyle(),
  });
  final LineStyle style;
  final String id;

  /// When it was saved.
  final DateTime at;

  /// The same moment as it stood in the file, with the local time and offset
  /// of the place it was written: "2026-12-26T17:41:30.000+00:00".
  final String written;
  final String text;

  /// When it was last corrected or deleted.
  final DateTime? edited;
  final bool deleted;

  /// The calendar date where it was written, wherever it is read.
  DateTime get day => parseDay(written.substring(0, 10));
  String get time => written.substring(11, 16);

  MeigenLine corrected(String next, LineStyle style, DateTime now) =>
      MeigenLine(
        id: id,
        at: at,
        written: written,
        text: next,
        edited: now,
        deleted: deleted,
        style: style,
      );
  MeigenLine asDeleted(DateTime now) =>
      MeigenLine(id: id, at: at, written: written, edited: now, deleted: true);

  static final _format = RegExp(
    r'^- (\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}\.\d{3}[+-]\d{2}:\d{2}) · (.*) '
    r'<!-- ([a-f0-9]{32})(?: (edited|deleted) (\S+))?'
    r'((?: (?:emoji|color|pattern)=\S+)*) -->$',
  );

  static MeigenLine? parse(String source) {
    final match = _format.firstMatch(source);
    if (match == null) return null;
    final at = DateTime.tryParse(match[1]!);
    final edited = match[5] == null ? null : DateTime.tryParse(match[5]!);
    if (at == null || (match[5] != null && edited == null)) return null;
    try {
      parseDay(match[1]!.substring(0, 10));
    } on FormatException {
      return null;
    }
    final deleted = match[4] == 'deleted';
    return MeigenLine(
      id: match[3]!,
      at: at,
      written: match[1]!,
      text: deleted ? '' : match[2]!,
      edited: edited,
      deleted: deleted,
      style: deleted ? const LineStyle() : LineStyle.parse(match[6]!),
    );
  }

  String encode() =>
      '- $written · ${deleted ? '(deleted)' : text} <!-- $id'
      '${edited == null ? '' : ' ${deleted ? 'deleted' : 'edited'} ${stamp(edited!)}'}${deleted ? '' : style.encode()} -->';

  /// The version to keep of the same line from two devices: a deletion, or
  /// else the later correction. The choice does not depend on the order.
  static MeigenLine merge(MeigenLine a, MeigenLine b) {
    if (a.deleted != b.deleted) return a.deleted ? a : b;
    final first = a.edited ?? a.at, second = b.edited ?? b.at;
    final order = first.compareTo(second);
    if (order != 0) return order > 0 ? a : b;
    return a.encode().compareTo(b.encode()) >= 0 ? a : b;
  }
}

/// The local wall-clock time of [now] with its offset from UTC.
String writtenStamp(DateTime now, DateTime wall) {
  final instant = now.toUtc();
  final offset = Duration(
    minutes:
        (DateTime.utc(
                  wall.year,
                  wall.month,
                  wall.day,
                  wall.hour,
                  wall.minute,
                  wall.second,
                ).difference(instant).inSeconds /
                60)
            .round(),
  );
  String two(int n) => n.toString().padLeft(2, '0');
  final minutes = offset.inMinutes.abs();
  final shifted = instant.add(offset);
  return '${stamp(shifted).replaceFirst('Z', '')}'
      '${offset.isNegative ? '-' : '+'}${two(minutes ~/ 60)}:${two(minutes % 60)}';
}

/// Why a line cannot be saved, in words for the person who typed it.
class LineRefused implements Exception {
  const LineRefused(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Trims what was typed and refuses anything that is not one line.
String cleanLine(String typed) {
  final text = typed.trim();
  // Zero-width characters alone would save a line nobody can see.
  final visible = text.replaceAll(
    RegExp('[\\s\u00ad\u200b-\u200f\u2060-\u2064\ufeff]'),
    '',
  );
  if (visible.isEmpty) throw LineRefused(tr.meigenWriteSomethingFirst);
  if (RegExp('[\n\r\u000b\u000c\u0085\u2028\u2029]').hasMatch(text)) {
    throw LineRefused(tr.meigenKeepItToOneLine);
  }
  return text;
}

/// A Markdown file with one list item for each line. Anything else in it, such
/// as a heading or a note added by hand, is kept as it is above the list.
class MeigenDocument {
  const MeigenDocument({this.lines = const [], this.notes = const []});

  /// Newest first, including deleted ones.
  final List<MeigenLine> lines;
  final List<String> notes;

  List<MeigenLine> get visible => lines.where((line) => !line.deleted).toList();

  /// When the next line may be saved, from the latest one saved anywhere this
  /// file has come from. Null before the first.
  ///
  /// A line dated an hour or more ahead was saved while a clock was wrong. It
  /// holds back the next for an hour from when this device first saw it, as
  /// noted in [ahead], instead of until its own time has come and gone. Seeing
  /// it is never earlier than saving it, so the hour is never cut short.
  DateTime? unlocksAt(DateTime now, Map<String, DateTime> ahead) {
    DateTime? latest;
    for (final line in lines) {
      var until = line.at.add(cooldown);
      final seen = ahead[line.id];
      if (seen != null) {
        final free = seen.add(cooldown);
        if (line.at.isAfter(now)) {
          if (free.isBefore(until)) until = free;
        } else if (lines.any(
          (next) => !next.at.isBefore(free) && next.at.isBefore(line.at),
        )) {
          // Its wait was over long ago: another line has been saved since.
          continue;
        }
      }
      if (latest == null || until.isAfter(latest)) latest = until;
    }
    return latest;
  }

  MeigenLine? find(String id) =>
      lines.where((line) => line.id == id).firstOrNull;

  static List<MeigenLine> _sorted(Iterable<MeigenLine> lines) =>
      lines.toList()..sort((a, b) {
        final order = b.at.compareTo(a.at);
        return order != 0 ? order : a.id.compareTo(b.id);
      });

  MeigenDocument put(MeigenLine line) => MeigenDocument(
    lines: _sorted([
      for (final existing in lines)
        if (existing.id != line.id) existing,
      line,
    ]),
    notes: notes,
  );

  /// Everything in either copy. The same result whichever device merges.
  MeigenDocument merge(MeigenDocument other) {
    final all = {for (final line in lines) line.id: line};
    for (final line in other.lines) {
      final mine = all[line.id];
      all[line.id] = mine == null ? line : MeigenLine.merge(mine, line);
    }
    return MeigenDocument(
      lines: _sorted(all.values),
      notes: [
        ...notes,
        for (final note in other.notes)
          if (note.trim().isNotEmpty && !notes.contains(note)) note,
      ],
    );
  }

  static const _heading = '# Meigen';

  String encode() {
    final head = notes.isEmpty ? const [_heading, ''] : notes;
    return '${[...head, for (final line in lines) line.encode()].join('\n')}\n';
  }

  factory MeigenDocument.decode(String source) {
    final byId = <String, MeigenLine>{};
    final notes = <String>[];
    final text = source.startsWith('\uFEFF') ? source.substring(1) : source;
    final rows = text.split(RegExp(r'\r\n|\n|\r'));
    if (rows.last.isEmpty) rows.removeLast();
    for (final row in rows) {
      final line = MeigenLine.parse(row);
      if (line == null) {
        notes.add(row);
        continue;
      }
      final same = byId[line.id];
      byId[line.id] = same == null ? line : MeigenLine.merge(same, line);
    }
    return MeigenDocument(lines: _sorted(byId.values), notes: notes);
  }
}
