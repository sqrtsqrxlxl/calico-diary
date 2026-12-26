import 'document.dart';

enum TaskView { focus, upcoming, completed, all }

sealed class OutlineEntry {}

class OutlineHeading extends OutlineEntry {
  OutlineHeading(this.title, this.level, {required this.id});
  final String title;
  final String id;
  // 0 = document title, 1/2/3 = H1/H2/H3.
  final int level;
}

class OutlineTask extends OutlineEntry {
  OutlineTask(this.task, this.depth, {this.contextOnly = false});
  final TodoTask task;
  final int depth;
  final bool contextOnly;
}

List<OutlineEntry> buildOutline(
  TodoDocument document, {
  TaskView view = TaskView.focus,
  String? list,
  String? category,
  String search = '',
}) {
  final query = search.trim().toLowerCase();
  final matches = document.tasks
      .where(
        (task) =>
            (list == null || task.group.list == list) &&
            (category == null ||
                task.group.address == category ||
                task.group.address.startsWith('$category/')) &&
            '${task.title} ${task.description} ${task.group.label}'
                .toLowerCase()
                .contains(query) &&
            switch (view) {
              TaskView.focus => !task.done,
              TaskView.upcoming => task.waiting,
              TaskView.completed => task.done,
              TaskView.all => true,
            },
      )
      .toSet();
  final included = {...matches};
  // Include completed parents as context so upcoming children keep their place.
  for (final task in matches) {
    var parent = task.parent;
    while (parent != null &&
        parent.group == task.group &&
        // To do never brings a finished task back, even as context.
        !(view == TaskView.focus && parent.done) &&
        included.add(parent)) {
      parent = parent.parent;
    }
  }
  final byGroup = <TaskGroup, List<TodoTask>>{};
  final children = <TodoTask, List<TodoTask>>{};
  for (final task in document.tasks.where(included.contains)) {
    byGroup.putIfAbsent(task.group, () => []).add(task);
    if (task.parent != null &&
        task.parent!.group == task.group &&
        included.contains(task.parent)) {
      children.putIfAbsent(task.parent!, () => []).add(task);
    }
  }
  final result = <OutlineEntry>[];
  // Two lists may share a name; their headings still need an id each.
  final used = <String, int>{};
  void heading(String title, int level, String id) {
    final count = used.update(id, (n) => n + 1, ifAbsent: () => 1);
    result.add(
      OutlineHeading(title, level, id: count == 1 ? id : '$id\u0000$count'),
    );
  }

  String? previousList;
  var previousPath = <String>[];
  for (final group in document.displayGroups) {
    if (list != null && group.list != list) continue;
    if (category != null &&
        group.address != category &&
        !group.address.startsWith('$category/')) {
      continue;
    }
    final tasks = byGroup[group] ?? <TodoTask>[];
    if (tasks.isEmpty &&
        (query.isNotEmpty ||
            view == TaskView.upcoming ||
            view == TaskView.completed)) {
      continue;
    }
    if (previousList != group.list) {
      heading(group.list, 0, group.list);
      previousList = group.list;
      previousPath = [];
    }
    // Counted from the end of the name, which may hold a slash of its own.
    final path = group.address
        .substring(group.list.length)
        .split('/')
        .skip(1)
        .toList();
    var common = 0;
    while (common < path.length &&
        common < previousPath.length &&
        path[common] == previousPath[common]) {
      common++;
    }
    for (var i = common; i < group.headings.length; i++) {
      heading(
        group.headings[i],
        i + 1,
        '${group.list}\u0000${path.take(i + 1).join('/')}',
      );
    }
    previousPath = path;
    final emitted = <TodoTask>{};
    void emitTree(TodoTask root) {
      final stack = <(TodoTask, int)>[(root, 0)];
      while (stack.isNotEmpty) {
        final (task, depth) = stack.removeLast();
        if (!emitted.add(task)) continue;
        result.add(
          OutlineTask(task, depth, contextOnly: !matches.contains(task)),
        );
        for (final child in (children[task] ?? <TodoTask>[]).reversed) {
          stack.add((child, depth + 1));
        }
      }
    }

    for (final task in tasks) {
      if (task.parent == null ||
          task.parent!.group != group ||
          !included.contains(task.parent)) {
        emitTree(task);
      }
    }
    // Broken/circular links remain visible and editable.
    for (final task in tasks) {
      if (!emitted.contains(task)) emitTree(task);
    }
  }
  return result;
}
