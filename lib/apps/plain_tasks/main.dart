import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'controller.dart';
import 'document.dart';
import 'storage.dart';
import 'outline.dart';
import 'outline_view.dart';
import 'task_editor.dart';
import 'section_tree.dart';

void main(List<String> args) {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(PlainTasksApp(initialPath: args.firstOrNull));
}

const ink = Color(0xFF283A35);
const paper = Color(0xFFF8F7F2);
const green = Color(0xFF486D59);
const muted = Color(0xFF7A827A);

final plainTasksTheme = ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: paper,
  colorScheme: ColorScheme.fromSeed(seedColor: green, surface: paper),
  fontFamily: Platform.isWindows ? 'Segoe UI' : null,
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: ink),
    bodyLarge: TextStyle(color: ink),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: Color(0xFFE1E4DB)),
    ),
  ),
  dividerColor: const Color(0xFFE4E6DE),
);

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
  @override
  void initState() {
    super.initState();
    model = widget.controller ?? TodoController();
    model.addListener(changed);
    lifecycle = AppLifecycleListener(onResume: () => model.refresh());
    if (widget.controller == null) boot();
  }

  void changed() {
    if (mounted) setState(() {});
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
      model.error = 'Could not reopen your file: $e';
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
      model.error = e.toString();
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
    final initialGroup = selectedCategory == null
        ? document.groups
              .where((g) => selectedList == null || g.list == selectedList)
              .lastOrNull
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
                )
              : document.updateTask(
                  task,
                  title: value.title,
                  due: value.due,
                  notify: value.notify,
                  stars: value.stars,
                ),
        ),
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
        ? 'Add section'
        : 'Add subheading';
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
              decoration: InputDecoration(labelText: 'Name', errorText: error),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final title = name.text.trim();
                if (title.isEmpty ||
                    title.contains(RegExp(r'[\r\n]')) ||
                    (parent == null &&
                        (TodoDocument.parse(
                                  '$title\n',
                                ).groups.firstOrNull?.list !=
                                title ||
                            document.groups.any((g) => g.list == title)))) {
                  update(
                    () => error = 'Enter a unique plain name on one line.',
                  );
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
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
  }

  Widget navigation(bool compact) {
    final tasks = model.document.tasks;
    Widget destination(TaskView v, IconData icon, String label, int count) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: ListTile(
            dense: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            selected: view == v,
            selectedTileColor: const Color(0xFFE2E9DE),
            selectedColor: ink,
            leading: Icon(icon, size: 20),
            title: Text(label),
            trailing: Text('$count', style: const TextStyle(color: muted)),
            onTap: () {
              setState(() => view = v);
              if (compact) Navigator.pop(context);
            },
          ),
        );
    return SizedBox(
      width: 245,
      child: Material(
        color: const Color(0xFFF0F1E9),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 34, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (widget.onApps != null)
                    IconButton(
                      tooltip: 'Applications',
                      onPressed: widget.onApps,
                      icon: const Icon(Icons.apps_rounded),
                    )
                  else
                    const Icon(Icons.checklist_rounded, color: green),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'plain tasks',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.8,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              destination(
                TaskView.focus,
                Icons.radio_button_checked,
                'All tasks',
                tasks.where((t) => !t.done).length,
              ),
              destination(
                TaskView.upcoming,
                Icons.subdirectory_arrow_right,
                'Upcoming',
                tasks.where((t) => t.waiting).length,
              ),
              destination(
                TaskView.completed,
                Icons.check_circle_outline,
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
                  const Expanded(
                    child: Text(
                      'Your lists',
                      style: TextStyle(fontSize: 13, color: muted),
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
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                title: const Text('All lists', style: TextStyle(fontSize: 12)),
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
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.description_outlined,
                    size: 14,
                    color: muted,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      model.store?.name ?? 'scratchpad.txt',
                      style: const TextStyle(fontSize: 11, color: muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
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
    const titles = ['My Day', 'Upcoming', 'Completed', 'Everything'];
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
      icon: const Icon(Icons.edit_note, size: 20),
      label: const Text('Edit file'),
    );
    return Scaffold(
      drawer: compact ? Drawer(child: SafeArea(child: navigation(true))) : null,
      appBar: compact
          ? AppBar(
              title: listTitle(),
              actions: [
                if (widget.onApps != null)
                  IconButton(
                    tooltip: 'Applications',
                    onPressed: widget.onApps,
                    icon: const Icon(Icons.apps_rounded),
                  ),
                fileButton,
              ],
            )
          : null,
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
                      compact ? 20 : 44,
                      compact ? 8 : 28,
                      compact ? 20 : 44,
                      0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!compact)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: Row(
                              children: [
                                Expanded(child: listTitle()),
                                if (view != TaskView.focus)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Text(
                                      titles[view.index],
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                if (model.canUndo)
                                  IconButton(
                                    tooltip: 'Undo last change',
                                    onPressed: model.busy ? null : model.undo,
                                    icon: const Icon(
                                      Icons.undo_rounded,
                                      size: 19,
                                    ),
                                  ),
                                IconButton(
                                  tooltip: 'Reload file',
                                  onPressed: model.busy ? null : model.refresh,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 19,
                                  ),
                                ),
                                fileButton,
                              ],
                            ),
                          ),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                onChanged: (value) =>
                                    setState(() => search = value),
                                decoration: const InputDecoration(
                                  hintText: 'Find a task…',
                                  prefixIcon: Icon(Icons.search, size: 20),
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.icon(
                              onPressed: model.busy ? null : addTask,
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(compact ? 'Add' : 'Add task'),
                            ),
                          ],
                        ),
                        if (model.error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(
                              model.error!,
                              style: const TextStyle(
                                color: Color(0xFFA54836),
                                fontSize: 12,
                              ),
                            ),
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
                            onEdit: (task) => editTask(task: task),
                            onListChanged: (name) {
                              if (mounted && activeList.value != name) {
                                activeList.value = name;
                              }
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '$count ${count == 1 ? 'task' : 'tasks'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: muted,
                                  ),
                                ),
                              ),
                              if (model.preview)
                                const Text(
                                  'Unsaved preview',
                                  style: TextStyle(fontSize: 11, color: muted),
                                ),
                              if (compact && model.canUndo)
                                IconButton(
                                  tooltip: 'Undo last change',
                                  onPressed: model.busy ? null : model.undo,
                                  icon: const Icon(
                                    Icons.undo_rounded,
                                    size: 18,
                                  ),
                                ),
                            ],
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
    );
  }
}
