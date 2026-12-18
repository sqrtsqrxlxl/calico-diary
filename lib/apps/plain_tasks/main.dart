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
        ink,
        muted,
        onPrimary,
        palette,
        paper,
        roseWash,
        sand,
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
    final list = selectedList ?? activeList.value;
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
              : document.updateTask(
                  task,
                  title: value.title,
                  due: value.due,
                  notify: value.notify,
                  stars: value.stars,
                  description: value.description,
                ),
        ),
      ),
    );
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
        ? 'Add section'
        : 'Add subheading';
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
    return Scaffold(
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
      floatingActionButton: FloatingActionButton.extended(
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
                        if (compact)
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
                                          leading: Icon(Icons.refresh_rounded),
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
                        if (!compact)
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
                                  onPressed: model.busy ? null : model.refresh,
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
                        SearchField(
                          hint: 'Find a task…',
                          onChanged: (value) => setState(() => search = value),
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
    );
  }
}
