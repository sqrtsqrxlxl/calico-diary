import '../apps/media_log/model.dart';
import '../apps/plain_tasks/document.dart';
import 'events.dart';

/// What the app knows about a change to the tasks file beyond its text.
class TaskHint {
  const TaskHint({
    this.sameOrder = false,
    this.edited,
    this.removed = const {},
  });

  /// Every task is where it was in the list of tasks, whatever its line says.
  final bool sameOrder;

  /// The one task whose own line was rewritten, by its place before.
  final int? edited;

  /// Tasks taken out on purpose, by their place before.
  final Set<int> removed;

  Map<String, Object?> toJson() => {
    'sameOrder': sameOrder,
    'edited': edited,
    'removed': removed.toList(),
  };
  factory TaskHint.fromJson(Map<String, dynamic> value) => TaskHint(
    sameOrder: value['sameOrder'] as bool,
    edited: value['edited'] as int?,
    removed: {for (final i in value['removed'] as List) i as int},
  );
}

/// A task as far as its history is concerned.
class TaskRecord {
  const TaskRecord({
    this.id = '',
    required this.label,
    required this.place,
    required this.title,
    required this.done,
    required this.stars,
    this.due,
  });

  /// [label] names the list and folders it is in; [place] numbers them. A
  /// renamed folder keeps its place and a shifted one keeps its label, so only
  /// a task that really moved has neither.
  final String id, label, place, title;
  final bool done;
  final int stars;
  final String? due;

  TaskRecord withId(String id) => TaskRecord(
    id: id,
    label: label,
    place: place,
    title: title,
    done: done,
    stars: stars,
    due: due,
  );
  String get print => '$title\u0000$done\u0000$stars\u0000${due ?? ''}';

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'place': place,
    'title': title,
    'done': done,
    'stars': stars,
    if (due != null) 'due': due,
  };
  factory TaskRecord.fromJson(Map<String, dynamic> value) => TaskRecord(
    id: value['id'] as String,
    label: value['label'] as String,
    place: value['place'] as String,
    title: value['title'] as String,
    done: value['done'] as bool,
    stars: value['stars'] as int,
    due: value['due'] as String?,
  );
}

List<TaskRecord> taskRecords(TodoDocument document) {
  final places = <TaskGroup, String>{};
  var list = 0;
  String? previous;
  for (final group in document.groups) {
    if (previous != null &&
        (group.list != previous || group.headings.isEmpty)) {
      list++;
    }
    previous = group.list;
    places[group] = '$list${group.address.substring(group.list.length)}';
  }
  return [
    for (final task in document.tasks)
      TaskRecord(
        label: [task.group.list, ...task.group.headings].join('\u001f'),
        place: places[task.group]!,
        title: task.title,
        done: task.done,
        stars: task.stars,
        due: task.due,
      ),
  ];
}

/// How alike two titles are, from 0 to 1, by the pairs of letters they share.
double _alike(String a, String b) {
  final x = a.toLowerCase(), y = b.toLowerCase();
  if (x == y) return 1;
  if (x.length < 2 || y.length < 2) return 0;
  final pairs = <String, int>{};
  for (var i = 0; i < x.length - 1; i++) {
    pairs.update(x.substring(i, i + 2), (n) => n + 1, ifAbsent: () => 1);
  }
  var shared = 0;
  for (var i = 0; i < y.length - 1; i++) {
    final pair = y.substring(i, i + 2), left = pairs[pair] ?? 0;
    if (left > 0) {
      shared++;
      pairs[pair] = left - 1;
    }
  }
  return 2 * shared / (x.length + y.length - 2);
}

/// Which task in [before] each task in [after] is, or null for a new one.
List<int?> matchTasks(
  List<TaskRecord> before,
  List<TaskRecord> after, [
  TaskHint hint = const TaskHint(),
]) {
  if (hint.sameOrder && before.length == after.length) {
    return List.generate(after.length, (i) => i);
  }
  final result = List<int?>.filled(after.length, null);
  final free = {
    for (var i = 0; i < before.length; i++)
      if (!hint.removed.contains(i) && i != hint.edited) i,
  };
  void pass(Object Function(TaskRecord) key) {
    final waiting = <Object, List<int>>{};
    for (final i in free) {
      (waiting[key(before[i])] ??= []).add(i);
    }
    for (var j = 0; j < after.length; j++) {
      if (result[j] != null) continue;
      final found = waiting[key(after[j])];
      if (found == null || found.isEmpty) continue;
      result[j] = found.removeAt(0);
      free.remove(result[j]);
    }
  }

  pass((t) => (t.label, t.print));
  pass((t) => (t.place, t.print));
  pass((t) => (t.label, t.title));
  pass((t) => (t.place, t.title));
  pass((t) => t.print);
  pass((t) => t.title);

  final open = [
    for (var j = 0; j < after.length; j++)
      if (result[j] == null) j,
  ];
  if (hint.edited case final edited?) {
    if (open.length == 1) result[open.single] = edited;
    return result;
  }
  // A line rewritten where it stood: between the same neighbours, and still
  // reading much the same. Anything less is one task gone and another made.
  final taken = {for (final i in result) ?i};
  for (final j in open) {
    int? above;
    for (var k = j - 1; k >= 0 && above == null; k--) {
      if (after[k].place == after[j].place) above = result[k];
    }
    final candidates = [
      for (final i in free)
        if ((before[i].place == after[j].place ||
                before[i].label == after[j].label) &&
            i > (above ?? -1) &&
            !taken.any((t) => t > (above ?? -1) && t < i) &&
            _alike(before[i].title, after[j].title) >= .4)
          i,
    ];
    if (candidates.isEmpty) continue;
    result[j] = candidates.first;
    free.remove(candidates.first);
    taken.add(candidates.first);
  }
  return result;
}

DateTime? _due(TaskRecord task) => parseTaskDate(task.due)?.toUtc();

/// The events that turn [before] into [after], which must both have IDs.
List<WeekendEvent> taskEvents(
  List<TaskRecord> before,
  List<TaskRecord> after,
  DateTime at,
) {
  final old = {for (final task in before) task.id: task};
  final events = <WeekendEvent>[];
  for (final task in after) {
    final was = old.remove(task.id);
    void add(String action, [Object? value]) =>
        events.add(WeekendEvent(plainTasks, task.id, action, at, value));
    if (was == null) {
      add('Created');
      continue;
    }
    if (was.done != task.done) add(task.done ? 'Completed' : 'Reopened');
    if (was.label != task.label && was.place != task.place) {
      add('Moved');
    }
    if (was.title != task.title) add('Renamed');
    if (was.stars != task.stars) add('PriorityChanged', task.stars);
    final due = _due(task);
    // A due date nobody can read has no instant to write down.
    if (due != _due(was) && (due != null || task.due == null)) {
      add('Rescheduled', due == null ? null : fullStamp(due));
    }
  }
  for (final id in old.keys) {
    events.add(WeekendEvent(plainTasks, id, 'Deleted', at));
  }
  return events;
}

/// A title as far as its history is concerned.
class MediaRecord {
  const MediaRecord(this.id, this.title, this.tag, this.status, this.rating);
  MediaRecord.of(MediaEntry entry)
    : this(entry.id, entry.title, entry.tagId, entry.status.id, entry.rating);
  final String id, title, tag, status;
  final double? rating;
  @override
  bool operator ==(Object other) =>
      other is MediaRecord &&
      other.id == id &&
      other.title == title &&
      other.tag == tag &&
      other.status == status &&
      other.rating == rating;
  @override
  int get hashCode => Object.hash(id, title, tag, status, rating);
  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'tag': tag,
    'status': status,
    'rating': rating,
  };
  factory MediaRecord.fromJson(Map<String, dynamic> value) => MediaRecord(
    value['id'] as String,
    value['title'] as String,
    value['tag'] as String,
    value['status'] as String,
    (value['rating'] as num?)?.toDouble(),
  );
}

List<WeekendEvent> mediaEvents(
  List<MediaRecord> before,
  List<MediaRecord> after,
  DateTime at,
) {
  final old = {for (final entry in before) entry.id: entry};
  final events = <WeekendEvent>[];
  for (final entry in after) {
    final was = old.remove(entry.id);
    void add(String action, [Object? value]) =>
        events.add(WeekendEvent(mochaList, entry.id, action, at, value));
    if (was == null) {
      add('Created', entry.status);
      continue;
    }
    if (was.tag != entry.tag) add('Moved');
    if (was.title != entry.title) add('Renamed');
    if (was.status != entry.status) add('StatusChanged', entry.status);
    if (was.rating != entry.rating) add('RatingChanged', entry.rating);
  }
  for (final id in old.keys) {
    events.add(WeekendEvent(mochaList, id, 'Deleted', at));
  }
  return events;
}

/// A repeatable 32-digit ID made from [text], for records found rather than
/// made here, so that two devices name the same one alike.
String nameId(String text) {
  String half(int seed) {
    var hash = seed;
    for (final unit in text.codeUnits) {
      hash = (hash ^ unit) * 0x100000001b3;
      hash ^= hash >>> 29;
    }
    return (hash >>> 32).toRadixString(16).padLeft(8, '0') +
        (hash & 0xffffffff).toRadixString(16).padLeft(8, '0');
  }

  return half(0x1bf29ce484222325) + half(0x2545f4914f6cdd1d);
}
