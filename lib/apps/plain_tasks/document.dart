import '../../l10n/l10n.dart';

class SourceLine {
  SourceLine(this.text, this.ending);
  final String text;
  final String ending;
}

class TaskGroup {
  TaskGroup(this.list, this.headings, this.address, this.start);
  final String list;
  final List<String> headings;
  final String address;
  final int start;
  int end = 0;
  String get label => [list, ...headings].join(' / ');
}

class TodoTask {
  TodoTask({
    required this.line,
    required this.title,
    required this.done,
    required this.deferred,
    required this.group,
    required this.checkStart,
    required this.checkEnd,
    required this.stars,
    this.due,
    this.notify,
    this.reference,
    this.referenceTitle,
  });
  final int line, checkStart, checkEnd, stars;
  final String title;
  final bool done, deferred;
  final TaskGroup group;
  final String? due, notify, reference, referenceTitle;
  TodoTask? parent;
  String? warning;

  /// Free text written on the `>` lines directly under the task.
  String description = '';

  /// The line after the task and its description.
  late int noteEnd = line + 1;
  bool get waiting =>
      !done && deferred && (parent == null || !parent!.done || warning != null);
  DateTime? get dueDate => parseTaskDate(due);
}

final _taskZone = RegExp(r'\s+GMT([+-])(\d{1,2})(?::(\d{2}))?$');

/// How many minutes ahead of UTC the clocks were where a date was set, if it
/// says so.
int? taskOffset(String raw) {
  final zone = _taskZone.firstMatch(raw.trim());
  if (zone == null) return null;
  final minutes = int.parse(zone[2]!) * 60 + int.parse(zone[3] ?? '0');
  return zone[1] == '-' ? -minutes : minutes;
}

DateTime? parseTaskDate(String? input) {
  if (input == null) return null;
  var text = input.trim();
  final zone = _taskZone.firstMatch(text);
  if (zone != null) {
    text =
        '${text.substring(0, zone.start)}${zone[1]}${zone[2]!.padLeft(2, '0')}:${zone[3] ?? '00'}';
  }
  try {
    return DateTime.parse(text);
  } on FormatException {
    return null;
  }
}

class TodoDocument {
  TodoDocument._(this.source);
  final String source;
  final List<SourceLine> lines = [];
  final List<TodoTask> tasks = [];
  final List<TaskGroup> groups = [];
  final List<String> warnings = [];
  static final _task = RegExp(
    r'^(\s*)(?:\{([^|}]+?)(?:\s*\|\s*"(.*?)")?\s*\}\s*)?(->\s*)?\[([ xX]?)\]\s*(.*)$',
    // Some line separators end a line for `.` but not in this format.
    dotAll: true,
  );
  static final _heading = RegExp(r'^(={1,3})(.*?)\1$', dotAll: true);

  factory TodoDocument.parse(String source) {
    final doc = TodoDocument._(source);
    for (final m in RegExp(r'([^\r\n]*)(\r\n|\r|\n|$)').allMatches(source)) {
      if (m.start == source.length) break;
      doc.lines.add(SourceLine(m[1]!, m[2]!));
    }
    var list = 'My list';
    var expectTitle = true;
    final headings = <String>[];
    final counters = [0, 0, 0];
    TodoTask? previous;
    // The task whose description `>` lines may follow, until any other line.
    TodoTask? noteTarget;
    TaskGroup? group;
    void closeGroup(int end) {
      if (group != null) group!.end = end;
    }

    TaskGroup ensureGroup(int start) {
      if (group != null) return group!;
      group = TaskGroup(
        list,
        List.of(headings),
        [list, ...counters.take(headings.length)].join('/'),
        start,
      );
      doc.groups.add(group!);
      return group!;
    }

    for (var i = 0; i < doc.lines.length; i++) {
      var raw = doc.lines[i].text;
      final bom = i == 0 && raw.startsWith('\uFEFF') ? 1 : 0;
      if (bom == 1) raw = raw.substring(1);
      final text = raw.trim();
      if (noteTarget != null && text.startsWith('>')) {
        final note = text.substring(1);
        final value = note.startsWith(' ') ? note.substring(1) : note;
        noteTarget.description =
            noteTarget.description.isEmpty &&
                noteTarget.noteEnd == noteTarget.line + 1
            ? value
            : '${noteTarget.description}\n$value';
        noteTarget.noteEnd = i + 1;
        continue;
      }
      noteTarget = null;
      if (text.isEmpty ||
          text.startsWith('#') ||
          text == '<Todo-List>' ||
          text == '</Todo-List>') {
        continue;
      }
      if (text == '---') {
        closeGroup(i);
        group = null;
        expectTitle = true;
        previous = null;
        headings.clear();
        counters.fillRange(0, 3, 0);
        continue;
      }
      final h = _heading.firstMatch(text);
      if (h != null) {
        closeGroup(i);
        group = null;
        previous = null;
        expectTitle = false;
        final depth = 4 - h[1]!.length;
        while (headings.length < depth) {
          headings.add('Untitled');
        }
        headings[depth - 1] = h[2]!.trim();
        headings.removeRange(depth, headings.length);
        counters[depth - 1]++;
        for (var d = depth; d < 3; d++) {
          counters[d] = 0;
        }
        ensureGroup(i + 1);
        continue;
      }
      final m = _task.firstMatch(raw);
      if (m != null) {
        expectTitle = false;
        final fields = m[6]!.split(';');
        String? metadata(String key) {
          for (final field in fields.skip(1)) {
            if (field.trim().startsWith('$key ')) {
              return field.trim().substring(key.length + 1).trim();
            }
          }
          return null;
        }

        final starField = fields
            .skip(1)
            .map((s) => s.trim())
            .where((s) => RegExp(r'^\*+$').hasMatch(s));
        final checkStart = raw.indexOf(
          '[',
          m[2] == null ? 0 : raw.indexOf('}') + 1,
        );
        final task = TodoTask(
          line: i,
          title: fields.first.trim(),
          done: m[5]!.toLowerCase() == 'x',
          deferred: m[4] != null,
          group: ensureGroup(i),
          checkStart: checkStart + bom,
          checkEnd: raw.indexOf(']', checkStart) + 1 + bom,
          stars: starField.isEmpty ? 0 : starField.first.length,
          due: metadata('due'),
          notify: metadata('notify'),
          reference: m[2]?.trim(),
          referenceTitle: m[3],
        );
        if (task.deferred && task.reference == null) task.parent = previous;
        doc.tasks.add(task);
        previous = task;
        noteTarget = task;
        continue;
      }
      if (expectTitle) {
        list = text;
        expectTitle = false;
        ensureGroup(i + 1);
      } else {
        doc.warnings.add(tr.tasksLineWasKeptAsTextIt(n: i + 1));
      }
    }
    closeGroup(doc.lines.length);
    final byAddress = <String, List<TodoTask>>{};
    final byName = <(String, String), List<TodoTask>>{};
    for (final task in doc.tasks) {
      byAddress.putIfAbsent(task.group.address, () => []).add(task);
      byName.putIfAbsent((task.group.address, task.title), () => []).add(task);
      if (task.due != null && task.dueDate == null) {
        doc.warnings.add(
          tr.tasksLineHasAnUnrecognisedDueDate(n: task.line + 1),
        );
      }
    }
    for (final task in doc.tasks.where((t) => t.deferred)) {
      if (task.reference != null) {
        final matches = task.referenceTitle == null
            ? byAddress[task.reference] ?? <TodoTask>[]
            : byName[(task.reference!, task.referenceTitle!)] ?? <TodoTask>[];
        if (matches.length == 1) {
          task.parent = matches.single;
        } else {
          task.warning = matches.isEmpty
              ? tr.tasksParentNotFound
              : tr.tasksParentReferenceIsAmbiguous;
        }
      }
      if (task.parent == null) task.warning ??= tr.tasksNoParentInThisSection;
    }
    final visited = <TodoTask>{};
    for (final task in doc.tasks) {
      final path = <TodoTask>[];
      final inPath = <TodoTask, int>{};
      TodoTask? current = task;
      while (current != null && !visited.contains(current)) {
        if (inPath.containsKey(current)) {
          for (final member in path.skip(inPath[current]!)) {
            member.warning = tr.tasksCircularDependency;
          }
          break;
        }
        inPath[current] = path.length;
        path.add(current);
        current = current.parent;
      }
      visited.addAll(path);
    }
    for (final task in doc.tasks.where((t) => t.warning != null)) {
      doc.warnings.add(tr.tasksLine(n: task.line + 1, warning: task.warning!));
    }
    return doc;
  }

  String toggle(TodoTask task) {
    final line = lines[task.line];
    final replacement = line.text.replaceRange(
      task.checkStart,
      task.checkEnd,
      task.done ? '[]' : '[x]',
    );
    return [
      for (var i = 0; i < lines.length; i++)
        '${i == task.line ? replacement : lines[i].text}${lines[i].ending}',
    ].join();
  }

  /// Ticks off every task in [selection] that is not done yet.
  String completeTasks(Iterable<TodoTask> selection) {
    final open = {
      for (final task in selection)
        if (!task.done && !task.waiting) task.line: task,
    };
    return [
      for (var i = 0; i < lines.length; i++)
        '${open[i] == null ? lines[i].text : lines[i].text.replaceRange(open[i]!.checkStart, open[i]!.checkEnd, '[x]')}${lines[i].ending}',
    ].join();
  }

  /// Removes every task in [selection] together with its description. A task
  /// that came after a deleted one follows on from the task before that, or
  /// loses its link when there is none; otherwise it could never be ticked.
  String deleteTasks(Iterable<TodoTask> selection) {
    final gone = selection.toSet();
    final removed = _taskLines(gone);
    final freed = <int>{};
    TodoTask? before;
    for (final task in tasks) {
      if (gone.contains(task)) continue;
      if (gone.contains(task.parent)) {
        var parent = task.parent;
        if (task.reference == null) {
          while (gone.contains(parent) && parent!.reference == null) {
            parent = parent.parent;
          }
        }
        if (parent == null || parent != before) freed.add(task.line);
      }
      before = task;
    }
    return [
      for (var i = 0; i < lines.length; i++)
        if (!removed.contains(i))
          '${freed.contains(i) ? _unlinked(lines[i].text) : lines[i].text}${lines[i].ending}',
    ].join();
  }

  /// A task line without its `{List | "Task"}` and `->`.
  static String _unlinked(String text) =>
      text.replaceFirst(RegExp(r'(?:\{[^}]*\}\s*)?->\s*(?=\[)'), '');

  Set<int> _taskLines(Iterable<TodoTask> selection) => {
    for (final task in selection)
      for (var i = task.line; i < task.noteEnd; i++) i,
  };

  /// Moves every task in [selection], with its description, to the end of
  /// [target], keeping their order. Subtasks written with `->` under a moved
  /// task go with it; a moved subtask whose parent stays loses that link.
  String moveTasks(Iterable<TodoTask> selection, TaskGroup target) {
    final moving = selection.toSet();
    for (var grew = true; grew;) {
      grew = false;
      for (final task in tasks) {
        if (task.reference == null &&
            task.deferred &&
            moving.contains(task.parent) &&
            moving.add(task)) {
          grew = true;
        }
      }
    }
    final removed = _taskLines(moving);
    var end = lines.indexWhere((l) => l.text.trim() == '</Todo-List>');
    if (end < 0) end = lines.length;
    if (target.end < end) end = target.end;
    // Land after the target's last line that stays, not after blank lines
    // that separate it from the next heading.
    var insertAt = end;
    while (insertAt > target.start &&
        (removed.contains(insertAt - 1) ||
            lines[insertAt - 1].text.trim().isEmpty)) {
      insertAt--;
    }
    final block = <String>[];
    for (final task in tasks.where(moving.contains)) {
      for (var i = task.line; i < task.noteEnd; i++) {
        var text = lines[i].text;
        if (i == task.line &&
            task.deferred &&
            task.reference == null &&
            !moving.contains(task.parent)) {
          text = _unlinked(text);
        }
        block.add(
          '$text${lines[i].ending.isEmpty ? newline : lines[i].ending}',
        );
      }
    }
    final out = StringBuffer();
    for (var i = 0; i <= lines.length; i++) {
      if (i == insertAt) {
        if (out.isNotEmpty &&
            !out.toString().endsWith('\n') &&
            !out.toString().endsWith('\r')) {
          out.write(newline);
        }
        block.forEach(out.write);
      }
      if (i < lines.length && !removed.contains(i)) {
        out.write('${lines[i].text}${lines[i].ending}');
      }
    }
    return out.toString();
  }

  /// The lines that the list or folder [group] opens, with everything in it:
  /// for a folder, its heading down to the next heading at its level or
  /// above; for a list, its title down to the next `---`.
  (int, int) blockOf(TaskGroup group) {
    bool closes(String text, int depth) {
      if (text == '---' || text == '</Todo-List>') return true;
      final heading = _heading.firstMatch(text);
      return heading != null && 4 - heading[1]!.length <= depth;
    }

    final depth = group.headings.length;
    var start = group.start - 1;
    if (depth == 0 &&
        (start < 0 || lines[start].text.trim() != group.list.trim())) {
      start = group.start; // A list with no title line.
    }
    var end = start + 1;
    while (end < lines.length && !closes(lines[end].text.trim(), depth)) {
      end++;
    }
    return (start, end);
  }

  /// Renames the list or folder [group]. A list's new name also goes into the
  /// `{List/…}` links that point into it, so they keep working.
  String renameCategory(TaskGroup group, String name) {
    final title = name.trim();
    if (title.isEmpty ||
        title.contains(RegExp(r'[\r\n]')) ||
        (group.headings.isNotEmpty && title.contains('='))) {
      throw FormatException(tr.tasksEnterANameOnOneLine);
    }
    final (line, _) = blockOf(group);
    final text = lines[line].text;
    final String renamed;
    if (group.headings.isNotEmpty) {
      final mark = '=' * (4 - group.headings.length);
      final indent = RegExp(r'^\s*').firstMatch(text)![0]!;
      renamed = '$indent$mark$title$mark';
    } else if (text.trim() == group.list.trim()) {
      renamed = text.replaceFirst(group.list.trim(), title);
    } else {
      // A list with no title line gets one.
      return _insert(line, '$title$newline');
    }
    final link = group.headings.isEmpty
        ? RegExp('^(\\s*\\{\\s*)${RegExp.escape(group.list)}(?=\\s*[/|}])')
        : null;
    return [
      for (var i = 0; i < lines.length; i++)
        '${i == line
            ? renamed
            : link == null
            ? lines[i].text
            : lines[i].text.replaceFirstMapped(link, (m) => '${m[1]}$title')}${lines[i].ending}',
    ].join();
  }

  /// The tasks inside [group], its sub-folders included.
  List<TodoTask> tasksIn(TaskGroup group) {
    final (start, end) = blockOf(group);
    return [
      for (final task in tasks)
        if (task.line >= start && task.line < end) task,
    ];
  }

  /// Deletes the folder or list [group] with everything in it. With
  /// [keepTasks], a folder's tasks move up into the folder or list around it
  /// first, and only the headings go.
  String deleteCategory(TaskGroup group, {bool keepTasks = false}) {
    if (keepTasks && group.headings.isNotEmpty) {
      final parentAddress = group.address.substring(
        0,
        group.address.lastIndexOf('/'),
      );
      final parent = groups
          .where((g) => g.address == parentAddress && g.start < group.start)
          .lastOrNull;
      final inside = tasksIn(group);
      if (parent != null && inside.isNotEmpty) {
        final moved = TodoDocument.parse(moveTasks(inside, parent));
        final same = moved.groups
            .where((g) => g.address == group.address)
            .firstOrNull;
        if (same != null) return moved.deleteCategory(same);
      }
    }
    var (start, end) = blockOf(group);
    if (group.headings.isEmpty) {
      if (end < lines.length && lines[end].text.trim() == '---') {
        end++; // Take the separator after it, so the next list stays a list.
        while (end < lines.length && lines[end].text.trim().isEmpty) {
          end++;
        }
      } else {
        // The last list: take the separator before it instead.
        var before = start - 1;
        while (before >= 0 && lines[before].text.trim().isEmpty) {
          before--;
        }
        if (before >= 0 && lines[before].text.trim() == '---') start = before;
      }
    }
    // One blank line went in with the heading; let it go with it.
    if (start > 0 && lines[start - 1].text.trim().isEmpty) start--;
    return [
      for (var i = 0; i < lines.length; i++)
        if (i < start || i >= end) '${lines[i].text}${lines[i].ending}',
    ].join();
  }

  String editTask(TodoTask task, String replacement) => [
    for (var i = 0; i < lines.length; i++)
      '${i == task.line ? replacement : lines[i].text}${lines[i].ending}',
  ].join();

  String updateTask(
    TodoTask task, {
    required String title,
    required String due,
    required String notify,
    required int stars,
    String? description,
  }) {
    final raw = lines[task.line].text;
    final tail = raw.substring(task.checkEnd);
    final spacing = RegExp(r'^\s*').firstMatch(tail)![0]!;
    final fields = tail.split(';');
    final values = {
      'due': due.trim(),
      'notify': notify.trim(),
      'stars': '*' * stars,
    };
    final seen = <String>{};
    final next = <String>['${spacing.isEmpty ? ' ' : spacing}${title.trim()}'];
    for (final field in fields.skip(1)) {
      final trimmed = field.trim();
      final key = trimmed.startsWith('due ')
          ? 'due'
          : trimmed.startsWith('notify ')
          ? 'notify'
          : RegExp(r'^\*+$').hasMatch(trimmed)
          ? 'stars'
          : null;
      if (key == null) {
        next.add(field);
        continue;
      }
      if (seen.add(key) && values[key]!.isNotEmpty) {
        next.add(' ${key == 'stars' ? '' : '$key '}${values[key]}');
      }
    }
    for (final key in values.keys) {
      if (!seen.contains(key) && values[key]!.isNotEmpty) {
        next.add(' ${key == 'stars' ? '' : '$key '}${values[key]}');
      }
    }
    final indent = RegExp(r'^\s*').firstMatch(raw)![0]!;
    final notes = description == null
        ? null
        : noteLines(indent, description, lines[task.line].ending);
    final replacements = <int, String>{
      task.line: raw.substring(0, task.checkEnd) + next.join(';'),
    };
    // Explicit links use names: keep their targets intact when a parent is renamed.
    if (title.trim() != task.title) {
      for (final child in tasks.where(
        (t) => t.reference != null && t.parent == task,
      )) {
        final childRaw = replacements[child.line] ?? lines[child.line].text;
        final begin = childRaw.indexOf('{');
        final end = childRaw.indexOf('}', begin);
        replacements[child.line] = childRaw.replaceRange(
          begin,
          end + 1,
          '{${task.group.address} | "${title.trim()}"}',
        );
      }
    }
    if (notes == null) {
      return [
        for (var i = 0; i < lines.length; i++)
          '${replacements[i] ?? lines[i].text}${lines[i].ending}',
      ].join();
    }
    // The task and its description are one block: the task line, then its
    // `>` lines, ending the way the old block ended.
    final separator = lines[task.line].ending.isEmpty
        ? newline
        : lines[task.line].ending;
    final block =
        [replacements[task.line]!, ...notes].join(separator) +
        lines[task.noteEnd - 1].ending;
    return [
      for (var i = 0; i < lines.length; i++)
        if (i == task.line)
          block
        else if (i < task.line || i >= task.noteEnd)
          '${replacements[i] ?? lines[i].text}${lines[i].ending}',
    ].join();
  }

  /// The `>` lines that hold [description], without their final line break.
  List<String> noteLines(String indent, String description, String ending) {
    final parts = description.replaceAll(RegExp('\r\n?'), '\n').split('\n');
    while (parts.isNotEmpty && parts.last.trim().isEmpty) {
      parts.removeLast();
    }
    while (parts.isNotEmpty && parts.first.trim().isEmpty) {
      parts.removeAt(0);
    }
    return [
      for (final part in parts)
        part.trimRight().isEmpty
            ? '$indent  >'
            : '$indent  > ${part.trimRight()}',
    ];
  }

  /// Removes a task and its description lines.
  String deleteTask(TodoTask task) => deleteTasks([task]);

  /// The groups in the order the app shows them: the list called My Day
  /// first, wherever it sits in the file, then the rest in file order.
  List<TaskGroup> get displayGroups => [
    ...groups.where((g) => isMyDay(g.list)),
    ...groups.where((g) => !isMyDay(g.list)),
  ];

  /// Every list's name, in [displayGroups] order.
  List<String> get listNames => {
    for (final g in displayGroups)
      if (g.list.isNotEmpty) g.list,
  }.toList();

  static bool isMyDay(String list) => list.trim().toLowerCase() == 'my day';

  String get newline =>
      lines.map((l) => l.ending).where((s) => s.isNotEmpty).firstOrNull ?? '\n';

  String _insert(int index, String text) {
    final before = lines.take(index).map((l) => l.text + l.ending).join();
    final after = lines.skip(index).map((l) => l.text + l.ending).join();
    return '$before${before.isEmpty || before.endsWith('\n') || before.endsWith('\r') ? '' : newline}$text$after';
  }

  String addCategory(String title, {TaskGroup? parent}) {
    final name = title.trim();
    if (name.isEmpty || name.contains(RegExp(r'[\r\n]'))) {
      throw FormatException(tr.tasksEnterANameOnOneLine);
    }
    if (parent != null && name.contains('=')) {
      throw FormatException(tr.taskInvalidFolderName);
    }
    if (parent != null && parent.headings.length >= 3) {
      throw FormatException(tr.tasksThereAreThreeHeadingLevels);
    }
    var end = lines.indexWhere((l) => l.text.trim() == '</Todo-List>');
    if (end < 0) end = lines.length;
    if (parent == null) {
      return _insert(
        end,
        '${groups.isEmpty ? '' : '$newline---$newline$newline'}$name$newline$newline',
      );
    }
    for (var i = parent.start; i < end; i++) {
      final text = lines[i].text.trim();
      final heading = _heading.firstMatch(text);
      if (text == '---' ||
          (heading != null &&
              4 - heading[1]!.length <= parent.headings.length)) {
        end = i;
        break;
      }
    }
    final mark = '=' * (3 - parent.headings.length);
    return _insert(end, '$newline$mark$name$mark$newline');
  }

  String add(
    String title,
    TaskGroup? group, {
    String due = '',
    String notify = '',
    int stars = 0,
    String description = '',
  }) {
    final notes = noteLines('', description, newline);
    final task =
        '[] ${title.trim()}${due.trim().isEmpty ? '' : '; due ${due.trim()}'}${notify.trim().isEmpty ? '' : '; notify ${notify.trim()}'}${stars == 0 ? '' : '; ${'*' * stars}'}';
    // The last group runs to the end of the file, so keep the new task in
    // front of an optional closing marker.
    var end = lines.indexWhere((l) => l.text.trim() == '</Todo-List>');
    if (end < 0) end = lines.length;
    if (group != null && group.end < end) end = group.end;
    return _insert(
      end,
      '$task$newline${notes.isEmpty ? '' : '${notes.join(newline)}$newline'}',
    );
  }
}
