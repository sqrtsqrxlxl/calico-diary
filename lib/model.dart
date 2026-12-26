import 'dart:convert';
import 'dart:math';
import 'journey.dart';
import 'l10n/l10n.dart';

String newId() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

String dayKey(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

DateTime calendarDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);
DateTime shiftDay(DateTime value, int days) =>
    DateTime(value.year, value.month, value.day + days);
String slotKey(DateTime day, int slot) =>
    '${dayKey(day)}/${slot.toString().padLeft(2, '0')}';
String slotTime(int slot) =>
    '${(slot ~/ 2).toString().padLeft(2, '0')}:${slot.isEven ? '00' : '30'}';
String hoursLabel(int blocks) =>
    tr.sharedH(hours: blocks.isEven ? '${blocks ~/ 2}' : '${blocks ~/ 2}.5');

class ActivityTag {
  const ActivityTag({
    required this.id,
    required this.name,
    required this.color,
    this.archived = false,
  });
  final String id;
  final String name;
  final int color;
  final bool archived;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'color': color,
    'archived': archived,
  };
  factory ActivityTag.fromJson(Map<String, dynamic> json) => ActivityTag(
    id: json['id'] as String,
    name: json['name'] as String,
    color: json['color'] as int,
    archived: json['archived'] as bool,
  );
}

class Change {
  const Change(this.kind, this.key, this.value);
  final String kind;
  final String key;
  final Object? value;
  Map<String, dynamic> toJson() => {'kind': kind, 'key': key, 'value': value};
}

class JournalEvent {
  const JournalEvent({
    required this.id,
    required this.clock,
    required this.changes,
  });
  final String id;
  final int clock;
  final List<Change> changes;
  String get filename => 'evt-$id.json';
  String encode() =>
      '${jsonEncode({'schema': 1, 'id': id, 'clock': clock, 'changes': changes.map((c) => c.toJson()).toList()})}\n';

  factory JournalEvent.decode(String source, String filename) {
    try {
      final data = jsonDecode(source) as Map<String, dynamic>;
      final id = data['id'] as String;
      final clock = data['clock'] as int;
      if (data['schema'] != 1 ||
          !RegExp(r'^[a-f0-9]{32}$').hasMatch(id) ||
          filename != 'evt-$id.json' ||
          clock < 1) {
        throw FormatException(tr.kronoInvalidEventHeader);
      }
      final changes = (data['changes'] as List).map((item) {
        final kind = item['kind'] as String;
        final key = item['key'] as String;
        final value = item['value'];
        if (kind == 'slot') {
          final parts = key.split('/');
          final date = parts.length == 2 ? DateTime.tryParse(parts[0]) : null;
          final index = parts.length == 2 ? int.tryParse(parts[1]) : null;
          if (date == null ||
              dayKey(date) != parts[0] ||
              index == null ||
              index < 0 ||
              index > 47 ||
              slotKey(date, index) != key ||
              (value != null && (value is! String || value.isEmpty))) {
            throw FormatException(tr.kronoInvalidSlot);
          }
        } else if (kind == 'tag') {
          final tag = ActivityTag.fromJson(
            Map<String, dynamic>.from(value as Map),
          );
          if (key != tag.id ||
              key.isEmpty ||
              tag.name.trim().isEmpty ||
              tag.name.length > 40 ||
              tag.color < 0xff000000 ||
              tag.color > 0xffffffff) {
            throw FormatException(tr.mediaInvalidTag);
          }
        } else {
          throw FormatException(tr.kronoUnknownChange);
        }
        return Change(kind, key, value);
      }).toList();
      if (changes.isEmpty) throw FormatException(tr.kronoEmptyEvent);
      return JournalEvent(id: id, clock: clock, changes: changes);
    } catch (_) {
      throw FormatException(
        tr.kronoCannotReadTheOriginalIsUnchanged(name: filename),
      );
    }
  }
}

/// What [JournalState.totals] counts untagged time on board under. No tag has
/// this ID, because theirs are hex or a plain word.
const transitTotal = '*transit';

class JournalState {
  final Map<String, ActivityTag> tags = {};
  final Map<String, String> slots = {};

  /// By ID. After changing one, call [replan].
  final Map<String, Journey> journeys = {};
  int clock = 0;

  Itinerary? _itinerary;
  Itinerary get itinerary => _itinerary ??= Itinerary(journeys.values);
  void replan() => _itinerary = null;

  JournalState(Iterable<JournalEvent> events) {
    final sorted = events.toList()
      ..sort((a, b) {
        final order = a.clock.compareTo(b.clock);
        return order == 0 ? a.id.compareTo(b.id) : order;
      });
    for (final event in sorted) {
      clock = max(clock, event.clock);
      for (final change in event.changes) {
        if (change.kind == 'tag') {
          tags[change.key] = ActivityTag.fromJson(
            Map<String, dynamic>.from(change.value as Map),
          );
        } else if (change.value == null) {
          slots.remove(change.key);
        } else {
          slots[change.key] = change.value as String;
        }
      }
    }
  }

  List<ActivityTag> get activeTags =>
      tags.values.where((t) => !t.archived).toList()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  ActivityTag? tagAt(DateTime day, int slot) => tags[slots[slotKey(day, slot)]];

  /// The tag kept in [cell], wherever that is.
  String? tagIn(Cell cell) => switch (cell) {
    SlotCell(:final wall) => slots[wallKey(wall)],
    JourneyCell(:final journey, :final index, :final aboard) =>
      aboard
          ? journeys[journey]?.aboard[index]
          : journeys[journey]?.again[index],
  };

  /// Blocks for each tag. Time on board with no tag of its own counts under
  /// [transitTotal]. A journey counts in full on the date it leaves.
  Map<String, int> totals(DateTime start, int days) {
    final result = <String, int>{};
    void add(String id, [int blocks = 1]) =>
        result.update(id, (v) => v + blocks, ifAbsent: () => blocks);
    final from = wallSlot(start, 0), to = wallSlot(shiftDay(start, days), 0);
    for (var wall = from; wall < to; wall++) {
      final id = slots[wallKey(wall)];
      if (id != null && itinerary.lived(wall)) add(id);
    }
    for (final (i, journey) in itinerary.journeys.indexed) {
      if (!journey.ready) continue;
      if (journey.start >= from && journey.start < to) {
        var untagged = 0;
        for (var n = 0; n < journey.blocks; n++) {
          final id = journey.aboard[n];
          id == null ? untagged++ : add(id);
        }
        if (untagged > 0) add(transitTotal, untagged);
      }
      final next = itinerary.journeys.elementAtOrNull(i + 1);
      for (final MapEntry(key: wall, value: id) in journey.again.entries) {
        if (wall >= from &&
            wall < to &&
            wall >= journey.arrival &&
            (next == null || wall < next.start) &&
            itinerary.cellAt(i + 1, wall) is JourneyCell) {
          add(id);
        }
      }
    }
    return result;
  }

  /// How many blocks [days] dates really last: more than 48 each after a
  /// journey west, and fewer after one east.
  int capacity(DateTime start, int days) {
    final from = wallSlot(start, 0), to = wallSlot(shiftDay(start, days), 0);
    return itinerary.journeys
        .where((j) => j.ready && j.start >= from && j.start < to)
        .fold(to - from, (sum, j) => sum + j.blocks - (j.arrival - j.start));
  }
}

/// Backgrounds for cards: light pastels for dark text, then a few deep colours
/// for white text.
const cardColors = <int>[
  0xffffd0c2,
  0xffffdcbf,
  0xfffff0bd,
  0xffe9f2c2,
  0xffcfeecf,
  0xffc6eee7,
  0xffcde4fa,
  0xffd9d7fa,
  0xffecd6f6,
  0xfffbd3e0,
  0xffefe3d5,
  0xffe2e6ec,
  0xff4a3b66,
  0xff2c4866,
  0xff2b5548,
  0xff5d2e46,
];

/// The pastel shown for each dusty colour that cards were offered until 0.2.8.
/// The file keeps what was chosen. The Android widgets have the same list.
const _softened = {
  0xffc98a6b: 0xffffdcbf,
  0xffcfa66e: 0xfffff0bd,
  0xffa3a67c: 0xffe9f2c2,
  0xff86a08a: 0xffcfeecf,
  0xff6f9a98: 0xffc6eee7,
  0xff7f93ad: 0xffcde4fa,
  0xff9a88b0: 0xffd9d7fa,
  0xffb08aa3: 0xffecd6f6,
  0xffd4a5a5: 0xfffbd3e0,
  0xffb87d6d: 0xffffd0c2,
  0xff8a5a72: 0xffecd6f6,
};
int? cardColor(int? saved) => _softened[saved] ?? saved;

const tagColors = <int>[
  // Desert Rose: dusty tones that sit with the app's palette.
  0xffc98a6b,
  0xffcfa66e,
  0xffa3a67c,
  0xff86a08a,
  0xff6f9a98,
  0xff7f93ad,
  0xff9a88b0,
  0xffb08aa3,
  0xffd4a5a5,
  0xffb87d6d,
  0xff8a5a72,
  0xff5d2e46,
  0xffffb7a5,
  0xffffd4a3,
  0xffffe7a0,
  0xffd6e5a2,
  0xffafe0cb,
  0xffa9e0e5,
  0xffb1d5f5,
  0xffc4c3ed,
  0xffdfbde8,
  0xfff4bfd4,
  0xffe8d4c1,
  0xffd7dce0,
  0xffe94f64,
  0xffef7c35,
  0xffe4b52d,
  0xff85b945,
  0xff28a879,
  0xff20a8ad,
  0xff328ccc,
  0xff5964ce,
  0xff9459ce,
  0xffce59a3,
  0xffa66d48,
  0xff52667a,
  0xff923d4d,
  0xffa9512c,
  0xff92762e,
  0xff4e743d,
  0xff2f7061,
  0xff306b80,
  0xff365384,
  0xff54437d,
  0xff77466e,
  0xff836a5b,
  0xff9d9e94,
  0xff343a40,
];

/// The name a ready-made group is shown under.
String presetLabel(String preset) =>
    preset == 'Focus' ? tr.kronoFocus : tr.kronoEveryday;

/// The tags of a ready-made group, named in the interface's language. Once
/// added, the names belong to the person and are never translated again.
List<ActivityTag> presetTags(String preset) => [
  for (final tag in presets[preset]!)
    ActivityTag(
      id: tag.id,
      name: switch (tag.id) {
        'sleep' => tr.kronoSleep,
        'work' => tr.kronoWork,
        'food' => tr.kronoFood,
        'move' => tr.presetMove,
        'life' => tr.kronoLife,
        'rest' => tr.kronoRest,
        'deep-work' => tr.kronoDeepWork,
        'learning' => tr.kronoLearning,
        'creating' => tr.kronoCreating,
        'admin' => tr.kronoAdmin,
        'break' => tr.kronoBreak,
        _ => tag.name,
      },
      color: tag.color,
    ),
];

const presets = <String, List<ActivityTag>>{
  'Everyday': [
    ActivityTag(id: 'sleep', name: 'Sleep', color: 0xff9a88b0),
    ActivityTag(id: 'work', name: 'Work', color: 0xff7f93ad),
    ActivityTag(id: 'food', name: 'Food', color: 0xffcfa66e),
    ActivityTag(id: 'move', name: 'Move', color: 0xff86a08a),
    ActivityTag(id: 'life', name: 'Life', color: 0xffc98a6b),
    ActivityTag(id: 'rest', name: 'Rest', color: 0xff6f9a98),
  ],
  'Focus': [
    ActivityTag(id: 'deep-work', name: 'Deep work', color: 0xff5d2e46),
    ActivityTag(id: 'learning', name: 'Learning', color: 0xffa3a67c),
    ActivityTag(id: 'creating', name: 'Creating', color: 0xffb08aa3),
    ActivityTag(id: 'admin', name: 'Admin', color: 0xffb87d6d),
    ActivityTag(id: 'break', name: 'Break', color: 0xff86a08a),
  ],
};
