import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'controller.dart';
import 'document.dart';
import 'storage.dart';
import 'outline.dart';
import 'outline_view.dart';
import 'task_editor.dart';
import 'section_tree.dart';
import '../../portable.dart' show describeError;
import '../../theme.dart'
    show
        ErrorBanner,
        HomeButton,
        PebbleButton,
        PillTabs,
        SearchField,
        burgundy,
        danger,
        ink,
        muted,
        noticeTime,
        onPrimary,
        palette,
        paper,
        roseWash,
        sand,
        accent,
        toolboxLocalizations,
        toolboxTheme;

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(PlainTasksApp(initialPath: args.firstOrNull));
}

Color get green => burgundy;

ThemeData get plainTasksTheme => toolboxTheme();

class PlainTasksApp extends StatelessWidget {
  const PlainTasksApp({
    super.key,
    this.initialPath,
    this.controller,
    this.onApps,
    this.onDataFolder,
  });
  final String? initialPath;
  final TodoController? controller;
  final VoidCallback? onApps;
  final VoidCallback? onDataFolder;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Plain Tasks',
    debugShowCheckedModeBanner: false,
    theme: plainTasksTheme,
    localizationsDelegates: toolboxLocalizations,
    home: TaskHome(
      initialPath: initialPath,
      controller: controller,
      onApps: onApps,
      onDataFolder: onDataFolder,
    ),
  );
}

class TaskHome extends StatefulWidget {
  const TaskHome({
    super.key,
    this.initialPath,
    this.controller,
    this.onApps,
    this.onDataFolder,
  });
  final String? initialPath;
  final TodoController? controller;
  final VoidCallback? onApps;
  final VoidCallback? onDataFolder;
  @override
  State<TaskHome> createState() => _TaskHomeState();
}

class _TaskHomeState extends State<TaskHome> {
  late final TodoController model;
  late final AppLifecycleListener lifecycle;
  TaskView view = TaskView.focus;
  String? selectedList;
  String? selectedCategory;
  String search = '';
  final ValueNotifier<String?> activeList = ValueNotifier(null);

  /// Tasks picked with a long press for a batch change. They belong to
  /// [_selectionSource]; any change to the file drops them.
  final Set<TodoTask> selection = {};
  TodoDocument? _selectionSource;
  @override
  void initState() {
    super.initState();
    model = widget.controller ?? TodoController();
    model.addListener(changed);
    lifecycle = AppLifecycleListener(onResume: () => model.refresh());
    if (widget.controller == null) boot();
  }

  void changed() {
    if (!identical(model.document, _selectionSource)) selection.clear();
    if (mounted) setState(() {});
  }

  void select(TodoTask task) {
    setState(() {
      if (!identical(model.document, _selectionSource)) selection.clear();
      _selectionSource = model.document;
      if (!selection.remove(task)) selection.add(task);
    });
  }

  void clearSelection() => setState(selection.clear);

  /// Saves one change to every picked task, then offers Undo.
  Future<void> batch(String next, String message) async {
    final saved = await model.save(_selectionSource!.source, next);
    if (!saved || !mounted) return;
    setState(selection.clear);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: noticeTime,
          content: Text(message),
          action: SnackBarAction(label: 'Undo', onPressed: model.undo),
        ),
      );
  }

  String _count(int n) => '$n ${n == 1 ? 'task' : 'tasks'}';

  Future<void> completeSelected() {
    final open = selection.where((t) => !t.done && !t.waiting).length;
    return batch(
      _selectionSource!.completeTasks(selection),
      open == 0 ? 'Nothing left to tick off' : 'Ticked off ${_count(open)}',
    );
  }

  Future<void> deleteSelected() => batch(
    _selectionSource!.deleteTasks(selection),
    'Deleted ${_count(selection.length)}',
  );

  /// Asks where the picked tasks go, or for a new folder to put them in.
  Future<void> moveSelected() async {
    final document = _selectionSource!;
    final count = selection.length;
    final choice = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .7,
        maxChildSize: .94,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Text(
                'Move ${_count(count)} to…',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -.5,
                ),
              ),
            ),
            ListTile(
              key: const ValueKey('move-new-folder'),
              tileColor: roseWash,
              leading: Icon(Icons.create_new_folder_rounded, color: accent),
              title: const Text(
                'New folder',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: const Text('Make one and move the tasks into it'),
              onTap: () => Navigator.pop(sheet, 'new'),
            ),
            const SizedBox(height: 8),
            for (final group in document.displayGroups)
              ListTile(
                key: ValueKey('move-to-${group.address}-${group.label}'),
                contentPadding: EdgeInsets.only(
                  left: 12.0 + group.headings.length * 18,
                  right: 12,
                ),
                leading: Icon(
                  group.headings.isEmpty
                      ? Icons.list_alt_rounded
                      : Icons.folder_rounded,
                  color: group.headings.isEmpty ? burgundy : accent,
                ),
                title: Text(
                  group.headings.isEmpty ? group.list : group.headings.last,
                  style: TextStyle(
                    fontWeight: group.headings.isEmpty
                        ? FontWeight.w800
                        : FontWeight.w700,
                  ),
                ),
                onTap: () => Navigator.pop(sheet, group),
              ),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice is TaskGroup) {
      await batch(
        document.moveTasks(selection, choice),
        'Moved ${_count(count)} to ${choice.headings.lastOrNull ?? choice.list}',
      );
    } else {
      await newFolderFor(document);
    }
  }

  /// Makes a folder (a section in a list, or a whole new list) and moves the
  /// picked tasks into it, as one change.
  Future<void> newFolderFor(TodoDocument document) async {
    final lists = document.listNames;
    // Where the new folder can go: inside any list, or any folder that can
    // still hold one (three levels at most). Null makes it a list of its own.
    final places = [
      for (final g in document.displayGroups)
        if (g.list.isNotEmpty && g.headings.length < 3) g,
    ];
    TaskGroup? inside = places
        .where(
          (g) => g.list == selection.first.group.list && g.headings.isEmpty,
        )
        .firstOrNull;
    String where(TaskGroup? parent, String title) => [
      if (parent != null) ...[parent.list, ...parent.headings],
      title.isEmpty ? 'New folder' : title,
    ].join(' › ');
    final name = TextEditingController();
    String? error;
    final moving = [
      for (final task in document.tasks)
        if (selection.contains(task)) document.tasks.indexOf(task),
    ];
    Future<void> create(BuildContext dialog, StateSetter update) async {
      final title = name.text.trim();
      final parent = inside;
      final newList = parent == null;
      if (title.isEmpty ||
          title.contains(RegExp(r'[\r\n=]')) ||
          (newList &&
              (TodoDocument.parse('$title\n').groups.firstOrNull?.list !=
                      title ||
                  lists.contains(title)))) {
        update(
          () => error = newList
              ? 'Enter a name that no other list uses.'
              : 'Enter a name on one line, without "=".',
        );
        return;
      }
      final next = TodoDocument.parse(
        document.addCategory(title, parent: parent),
      );
      final target = next.groups.lastWhere(
        (g) => parent == null
            ? g.list == title && g.headings.isEmpty
            : g.list == parent.list &&
                  g.headings.length == parent.headings.length + 1 &&
                  (parent.headings.isEmpty ||
                      g.address.startsWith('${parent.address}/')) &&
                  g.headings.last == title,
      );
      final saved = await model.save(
        document.source,
        next.moveTasks([for (final i in moving) next.tasks[i]], target),
      );
      if (!dialog.mounted) return;
      if (!saved) {
        update(() => error = model.error);
        return;
      }
      Navigator.pop(dialog);
      if (!mounted) return;
      setState(selection.clear);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            persist: false,
            duration: noticeTime,
            content: Text('Moved ${_count(moving.length)} to $title'),
            action: SnackBarAction(label: 'Undo', onPressed: model.undo),
          ),
        );
    }

    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('New folder'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const ValueKey('new-folder-name'),
                  controller: name,
                  autofocus: true,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => create(dialog, update),
                  decoration: InputDecoration(
                    labelText: 'Name',
                    errorText: error,
                    errorMaxLines: 2,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Put it inside',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 230),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final option in [...places, null])
                        ListTile(
                          key: ValueKey(
                            'folder-place-${option?.address ?? 'new-list'}',
                          ),
                          dense: true,
                          selected: identical(inside, option),
                          selectedTileColor: roseWash,
                          selectedColor: burgundy,
                          contentPadding: EdgeInsets.only(
                            left: 10.0 + (option?.headings.length ?? 0) * 18,
                            right: 8,
                          ),
                          leading: Icon(
                            option == null
                                ? Icons.playlist_add_rounded
                                : option.headings.isEmpty
                                ? Icons.list_alt_rounded
                                : Icons.folder_rounded,
                            size: 19,
                            color: option == null ? muted : accent,
                          ),
                          minLeadingWidth: 0,
                          title: Text(
                            option == null
                                ? 'Nothing: make it a new list'
                                : option.headings.lastOrNull ?? option.list,
                            style: TextStyle(
                              fontWeight: option?.headings.isEmpty ?? false
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                            ),
                          ),
                          trailing: identical(inside, option)
                              ? const Icon(Icons.check_rounded, size: 18)
                              : null,
                          onTap: () => update(() => inside = option),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                ValueListenableBuilder(
                  valueListenable: name,
                  builder: (context, _, _) => Text(
                    inside == null
                        ? 'A new list: ${name.text.trim().isEmpty ? 'New list' : name.text.trim()}'
                        : 'Goes here: ${where(inside, name.text.trim())}',
                    key: const ValueKey('new-folder-where'),
                    style: TextStyle(
                      fontSize: 13,
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('new-folder-create'),
              onPressed: () => create(dialog, update),
              child: const Text('Create and move'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
  }

  Future<void> boot() async {
    model.loadPreview(
      await rootBundle.loadString('assets/plain_tasks/scratchpad.txt'),
    );
    try {
      final store = widget.initialPath == null
          ? await restoreStore()
          : LocalTextStore(widget.initialPath!);
      if (store != null) await model.connect(store);
    } catch (e) {
      model.error = 'Could not reopen your file. ${describeError(e)}';
      changed();
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    activeList.dispose();
    model.removeListener(changed);
    if (widget.controller == null) model.dispose();
    super.dispose();
  }

  Future<void> choose({bool create = false}) async {
    try {
      final store = await pickStore(
        create: create,
        initial: '<Todo-List>\n\nMy Day\n\n===Tasks===\n',
      );
      if (store != null) {
        await model.connect(store);
        selectedList = null;
        selectedCategory = null;
      }
    } catch (e) {
      model.error = describeError(e);
      changed();
    }
  }

  Future<void> editSource() async {
    final expected = model.document.source;
    final text = TextEditingController(text: expected);
    String? error;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Edit file'),
          content: SizedBox(
            width: 800,
            height: 540,
            child: TextField(
              key: const ValueKey('source-editor'),
              controller: text,
              expands: true,
              maxLines: null,
              minLines: null,
              textAlignVertical: TextAlignVertical.top,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: InputDecoration(errorText: error),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final saved = await model.save(expected, text.text);
                if (!dialog.mounted) return;
                if (saved) {
                  Navigator.pop(dialog);
                } else {
                  update(() => error = model.error);
                }
              },
              child: const Text('Save changes'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    text.dispose();
  }

  Future<void> addTask() => editTask();

  Future<void> editTask({TodoTask? task}) async {
    final document = model.document;
    // With no list chosen in the sidebar, a new task goes to the list being
    // read rather than to whichever list happens to be last in the file.
    final list =
        selectedList ?? activeList.value ?? document.listNames.firstOrNull;
    final initialGroup = selectedCategory == null
        ? document.groups
                  .where((g) => list == null || g.list == list)
                  .lastOrNull ??
              document.groups.lastOrNull
        : document.groups
              .where((g) => g.address == selectedCategory)
              .firstOrNull;
    await showDialog<void>(
      context: context,
      builder: (_) => TaskEditor(
        document: document,
        task: task,
        initialGroup: initialGroup,
        error: () => model.error,
        onSave: (value) => model.save(
          document.source,
          task == null
              ? value.document.add(
                  value.title,
                  value.group,
                  due: value.due,
                  notify: value.notify,
                  stars: value.stars,
                  description: value.description,
                )
              : updateAndMove(document, task, value),
        ),
      ),
    );
  }

  /// Saves an edited task and, if its folder was changed in the editor,
  /// moves it there. A folder made in the editor adds no tasks, so the task
  /// keeps its place in the list of tasks.
  String updateAndMove(TodoDocument document, TodoTask task, TaskValues value) {
    final base = value.document;
    final index = document.tasks.indexOf(task);
    final edited = TodoDocument.parse(
      base.updateTask(
        base.tasks[index],
        title: value.title,
        due: value.due,
        notify: value.notify,
        stars: value.stars,
        description: value.description,
      ),
    );
    final target = value.group;
    if (target == null || target.address == task.group.address) {
      return edited.source;
    }
    final destination = edited.groups
        .where((g) => g.address == target.address)
        .firstOrNull;
    if (destination == null) return edited.source;
    return edited.moveTasks([edited.tasks[index]], destination);
  }

  /// Deletes a task (from a swipe) and offers the way back.
  Future<void> deleteTask(TodoTask task) async {
    final document = model.document;
    final saved = await model.save(document.source, document.deleteTask(task));
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: noticeTime,
          content: Text(
            'Deleted “${task.title}”',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(label: 'Undo', onPressed: model.undo),
        ),
      );
  }

  Future<void> addCategory({TaskGroup? parent}) async {
    final document = model.document;
    final name = TextEditingController();
    String? error;
    final label = parent == null
        ? 'Add list'
        : parent.headings.isEmpty
        ? 'Add folder'
        : 'Add subfolder';
    Future<void> create(BuildContext dialog, StateSetter update) async {
      final title = name.text.trim();
      if (title.isEmpty ||
          title.contains(RegExp(r'[\r\n]')) ||
          (parent == null &&
              (TodoDocument.parse('$title\n').groups.firstOrNull?.list !=
                      title ||
                  document.groups.any((g) => g.list == title)))) {
        update(() => error = 'Enter a name that no other list uses.');
        return;
      }
      final saved = await model.save(
        document.source,
        document.addCategory(title, parent: parent),
      );
      if (!dialog.mounted) return;
      if (saved) {
        setState(() {
          selectedList = parent?.list ?? title;
          selectedCategory = null;
        });
        Navigator.pop(dialog);
      } else {
        update(() => error = model.error);
      }
    }

    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(label),
          content: SizedBox(
            width: 360,
            child: TextField(
              key: const ValueKey('category-name'),
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => create(dialog, update),
              decoration: InputDecoration(
                labelText: 'Name',
                errorText: error,
                errorMaxLines: 2,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => create(dialog, update),
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
  }

  /// Asks for a new name for a list or folder.
  Future<void> renameCategory(CategoryNode node) async {
    final document = model.document;
    final group = node.group!;
    final list = node.level == 0;
    final name = TextEditingController(text: node.title);
    String? error;
    Future<void> rename(BuildContext dialog, StateSetter update) async {
      final title = name.text.trim();
      if (title == node.title) {
        Navigator.pop(dialog);
        return;
      }
      if (title.isEmpty ||
          title.contains(RegExp(r'[\r\n]')) ||
          (!list && title.contains('=')) ||
          (list &&
              (TodoDocument.parse('$title\n').groups.firstOrNull?.list !=
                      title ||
                  document.listNames.contains(title)))) {
        update(
          () => error = list
              ? 'Enter a name that no other list uses.'
              : 'Enter a name on one line, without "=".',
        );
        return;
      }
      final saved = await model.save(
        document.source,
        document.renameCategory(group, title),
      );
      if (!dialog.mounted) return;
      if (!saved) {
        update(() => error = model.error);
        return;
      }
      Navigator.pop(dialog);
      if (!mounted) return;
      setState(() {
        if (list && selectedList == node.list) selectedList = title;
        if (selectedCategory != null) selectedCategory = null;
      });
    }

    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(list ? 'Rename list' : 'Rename folder'),
          content: SizedBox(
            width: 360,
            child: TextField(
              key: const ValueKey('rename-field'),
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => rename(dialog, update),
              decoration: InputDecoration(
                labelText: 'Name',
                errorText: error,
                errorMaxLines: 2,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              key: const ValueKey('rename-save'),
              onPressed: () => rename(dialog, update),
              child: const Text('Rename'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
  }

  /// Deletes a list or folder after saying what goes with it. A folder's
  /// tasks can stay, moved up into the list or folder around it.
  Future<void> deleteCategory(CategoryNode node) async {
    final document = model.document;
    final group = node.group!;
    final list = node.level == 0;
    final count = document.tasksIn(group).length;
    final kind = list ? 'list' : 'folder';
    final parent = list
        ? null
        : group.headings.length == 1
        ? group.list
        : group.headings[group.headings.length - 2];
    final choice = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Delete “${node.title}”?'),
        content: Text(
          count == 0
              ? 'This $kind is empty.'
              : list
              ? 'Its ${_count(count)} and folders go with it.'
              : 'It holds ${_count(count)}. Keep them in “$parent”, or delete them too.',
          style: TextStyle(color: muted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          if (!list && count > 0)
            TextButton(
              key: const ValueKey('delete-keep-tasks'),
              onPressed: () => Navigator.pop(dialog, 'keep'),
              child: const Text('Keep tasks'),
            ),
          FilledButton(
            key: const ValueKey('delete-category'),
            style: FilledButton.styleFrom(backgroundColor: danger),
            onPressed: () => Navigator.pop(dialog, 'all'),
            child: Text(count == 0 ? 'Delete' : 'Delete all'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    final saved = await model.save(
      document.source,
      document.deleteCategory(group, keepTasks: choice == 'keep'),
    );
    if (!saved || !mounted) return;
    setState(() {
      if (selectedList == node.list && list) selectedList = null;
      selectedCategory = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          duration: noticeTime,
          content: Text('Deleted “${node.title}”'),
          action: SnackBarAction(label: 'Undo', onPressed: model.undo),
        ),
      );
  }

  Widget navigation(bool compact) {
    final tasks = model.document.tasks;
    Widget destination(TaskView v, IconData icon, String label, int count) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: ListTile(
            shape: const StadiumBorder(),
            selected: view == v,
            selectedTileColor: roseWash,
            selectedColor: burgundy,
            leading: Icon(icon, size: 21),
            title: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: view == v ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
            trailing: Text(
              '$count',
              style: TextStyle(color: muted, fontWeight: FontWeight.w700),
            ),
            onTap: () {
              setState(() => view = v);
              if (compact) Navigator.pop(context);
            },
          ),
        );
    return SizedBox(
      width: 270,
      child: Material(
        color: compact ? paper : palette.panel,
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, compact ? 16 : 30, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: burgundy,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      color: onPrimary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Plain Tasks',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              destination(
                TaskView.focus,
                Icons.radio_button_unchecked_rounded,
                'All tasks',
                tasks.where((t) => !t.done).length,
              ),
              destination(
                TaskView.upcoming,
                Icons.schedule_rounded,
                'Upcoming',
                tasks.where((t) => t.waiting).length,
              ),
              destination(
                TaskView.completed,
                Icons.check_circle_outline_rounded,
                'Completed',
                tasks.where((t) => t.done).length,
              ),
              destination(
                TaskView.all,
                Icons.notes_rounded,
                'Everything',
                tasks.length,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Your lists',
                      style: TextStyle(
                        fontSize: 14,
                        color: ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Add list',
                    onPressed: model.busy ? null : () => addCategory(),
                    constraints: const BoxConstraints.tightFor(
                      width: 28,
                      height: 32,
                    ),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.create_new_folder_outlined,
                      size: 18,
                    ),
                  ),
                ],
              ),
              ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                shape: const StadiumBorder(),
                selectedTileColor: roseWash,
                selectedColor: burgundy,
                leading: const Icon(Icons.all_inbox_rounded, size: 17),
                minLeadingWidth: 0,
                horizontalTitleGap: 10,
                title: const Text(
                  'All lists',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                selected: selectedList == null,
                onTap: () {
                  setState(() {
                    selectedList = null;
                    selectedCategory = null;
                  });
                  if (compact) Navigator.pop(context);
                },
              ),
              Expanded(
                child: SectionTree(
                  key: ValueKey('tree-${model.store?.location ?? 'preview'}'),
                  document: model.document,
                  selected: selectedCategory ?? selectedList,
                  onSelected: (node) {
                    setState(() {
                      selectedList = node.list;
                      selectedCategory = node.level == 0 ? null : node.address;
                    });
                    if (compact) Navigator.pop(context);
                  },
                  onAdd: model.busy
                      ? null
                      : (node) => addCategory(parent: node.group),
                  onRename: model.busy
                      ? null
                      : (node) {
                          if (compact) Navigator.pop(context);
                          renameCategory(node);
                        },
                  onDelete: model.busy
                      ? null
                      : (node) {
                          if (compact) Navigator.pop(context);
                          deleteCategory(node);
                        },
                ),
              ),
              const Divider(),
              if (widget.onDataFolder != null)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.folder_open_outlined, size: 19),
                  title: const Text('Data folder'),
                  onTap: () {
                    if (compact) Navigator.pop(context);
                    widget.onDataFolder!();
                  },
                ),
              if (widget.onDataFolder == null)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.folder_open_outlined, size: 19),
                  title: const Text('Open a text file'),
                  onTap: model.busy ? null : () => choose(),
                ),
              if (widget.onDataFolder == null)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.note_add_outlined, size: 19),
                  title: const Text('Create a text file'),
                  onTap: model.busy ? null : () => choose(create: true),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 780;
    final entries = buildOutline(
      model.document,
      view: view,
      list: selectedList,
      category: selectedCategory,
      search: search,
    );
    final count = entries
        .whereType<OutlineTask>()
        .where((r) => !r.contextOnly)
        .length;
    const titles = ['All tasks', 'Upcoming', 'Completed', 'Everything'];
    final listNames = entries
        .whereType<OutlineHeading>()
        .where((h) => h.level == 0)
        .map((h) => h.title)
        .toSet();
    Widget listTitle() => ValueListenableBuilder<String?>(
      valueListenable: activeList,
      builder: (context, current, _) => Text(
        listNames.contains(current)
            ? current!
            : listNames.firstOrNull ?? selectedList ?? 'My Day',
        key: const ValueKey('current-list-title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: compact ? 22 : 30,
          fontWeight: FontWeight.w700,
          color: ink,
          letterSpacing: -.7,
        ),
      ),
    );
    final fileButton = TextButton.icon(
      onPressed: model.busy ? null : () => editSource(),
      icon: const Icon(Icons.edit_note_rounded, size: 20),
      label: const Text('Edit file'),
    );
    final undo = PebbleButton(
      tooltip: 'Undo last change',
      onPressed: model.canUndo && !model.busy ? model.undo : null,
      icon: Icons.undo_rounded,
    );
    const tabViews = [TaskView.focus, TaskView.upcoming, TaskView.completed];
    final selecting = selection.isNotEmpty;
    final selectionBar = Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Stop selecting',
            onPressed: clearSelection,
            style: IconButton.styleFrom(
              backgroundColor: sand,
              fixedSize: const Size(42, 42),
            ),
            icon: const Icon(Icons.close_rounded, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '${selection.length} selected',
              key: const ValueKey('selection-count'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -.5,
              ),
            ),
          ),
          PebbleButton(
            tooltip: 'Move to folder',
            filled: true,
            onPressed: model.busy ? null : moveSelected,
            icon: Icons.drive_file_move_rounded,
          ),
          PebbleButton(
            tooltip: 'Mark done',
            onPressed: model.busy ? null : completeSelected,
            icon: Icons.done_all_rounded,
          ),
          PebbleButton(
            tooltip: 'Delete selected',
            onPressed: model.busy ? null : deleteSelected,
            icon: Icons.delete_outline_rounded,
          ),
        ],
      ),
    );
    final lists = model.document.listNames;
    // One list or all of them, one tap away above the tasks.
    final listFilter = lists.length < 2
        ? null
        : Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SizedBox(
              height: 40,
              child: ListView(
                key: const ValueKey('list-filter'),
                scrollDirection: Axis.horizontal,
                children: [
                  for (final name in [null, ...lists])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        showCheckmark: false,
                        selected: selectedList == name,
                        selectedColor: burgundy,
                        labelStyle: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: selectedList == name ? onPrimary : ink,
                        ),
                        label: Text(name ?? 'All lists'),
                        onSelected: (_) => setState(() {
                          selectedList = name;
                          selectedCategory = null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
          );
    return PopScope(
      canPop: !selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) clearSelection();
      },
      child: Scaffold(
        drawer: compact
            ? Drawer(
                width: 300,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.horizontal(
                    right: Radius.circular(28),
                  ),
                ),
                child: SafeArea(child: navigation(true)),
              )
            : null,
        floatingActionButton: selecting
            ? null
            : FloatingActionButton.extended(
                tooltip: 'New task',
                onPressed: model.busy ? null : addTask,
                icon: const Icon(Icons.add_rounded),
                label: const Text('New task'),
              ),
        body: SafeArea(
          child: Row(
            children: [
              if (!compact) navigation(false),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        compact ? 16 : 44,
                        compact ? 12 : 28,
                        compact ? 16 : 44,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (selecting) selectionBar,
                          if (compact && !selecting)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: Row(
                                children: [
                                  Builder(
                                    builder: (context) => IconButton(
                                      tooltip: 'Lists',
                                      onPressed: () =>
                                          Scaffold.of(context).openDrawer(),
                                      style: IconButton.styleFrom(
                                        backgroundColor: sand,
                                        fixedSize: const Size(42, 42),
                                      ),
                                      icon: const Icon(
                                        Icons.menu_rounded,
                                        size: 21,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text(
                                      'Plain Tasks',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -.6,
                                      ),
                                    ),
                                  ),
                                  undo,
                                  Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: PopupMenuButton<String>(
                                      tooltip: 'More',
                                      enabled: !model.busy,
                                      style: IconButton.styleFrom(
                                        backgroundColor: sand,
                                        fixedSize: const Size(42, 42),
                                      ),
                                      icon: const Icon(
                                        Icons.more_horiz_rounded,
                                        size: 21,
                                      ),
                                      onSelected: (value) => value == 'edit'
                                          ? editSource()
                                          : model.refresh(),
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(
                                              Icons.edit_note_rounded,
                                            ),
                                            title: Text('Edit file'),
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'reload',
                                          child: ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: Icon(
                                              Icons.refresh_rounded,
                                            ),
                                            title: Text('Reload file'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (widget.onApps != null)
                                    HomeButton(onPressed: widget.onApps),
                                ],
                              ),
                            ),
                          if (!compact && !selecting)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: Row(
                                children: [
                                  Expanded(child: listTitle()),
                                  Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Text(
                                      '${view == TaskView.focus ? '' : '${titles[view.index]} · '}'
                                      '$count ${count == 1 ? 'task' : 'tasks'}',
                                      style: TextStyle(
                                        color: muted,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  fileButton,
                                  PebbleButton(
                                    tooltip: 'Reload file',
                                    onPressed: model.busy
                                        ? null
                                        : model.refresh,
                                    icon: Icons.refresh_rounded,
                                  ),
                                  undo,
                                  if (widget.onApps != null)
                                    HomeButton(onPressed: widget.onApps),
                                ],
                              ),
                            ),
                          if (compact)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: PillTabs(
                                labels: const ['To do', 'Waiting', 'Done'],
                                selected: tabViews.indexOf(view),
                                onSelected: (i) =>
                                    setState(() => view = tabViews[i]),
                              ),
                            ),
                          ?listFilter,
                          SearchField(
                            hint: 'Find a task…',
                            onChanged: (value) =>
                                setState(() => search = value),
                          ),
                          if (model.error != null)
                            ErrorBanner(
                              message: model.error!,
                              actionLabel: 'Reload',
                              onAction: model.store == null || model.busy
                                  ? null
                                  : model.refresh,
                            ),
                          if (model.document.warnings.isNotEmpty)
                            TextButton.icon(
                              icon: const Icon(Icons.info_outline, size: 16),
                              label: Text(
                                '${model.document.warnings.length} file notes',
                              ),
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (context) => AlertDialog(
                                  title: const Text('File notes'),
                                  content: SingleChildScrollView(
                                    child: Text(
                                      model.document.warnings.join('\n\n'),
                                    ),
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text('Close'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Expanded(
                            child: TaskOutline(
                              key: ValueKey(model.store?.location ?? 'preview'),
                              searchQuery: search,
                              entries: entries,
                              busy: model.busy,
                              onToggle: model.toggle,
                              selection: selection,
                              onSelect: select,
                              animateCompletion: view == TaskView.focus,
                              onEdit: (task) => editTask(task: task),
                              onDelete: deleteTask,
                              onListChanged: (name) {
                                if (mounted && activeList.value != name) {
                                  activeList.value = name;
                                }
                              },
                            ),
                          ),
                          if (model.preview)
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Text(
                                'Unsaved preview',
                                style: TextStyle(fontSize: 12, color: muted),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
