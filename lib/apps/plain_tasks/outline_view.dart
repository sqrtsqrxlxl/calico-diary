import 'dart:async';
import 'package:flutter/material.dart';
import 'document.dart';
import 'outline.dart';
import 'completion_sweep.dart';
import 'task_editor.dart' show starGold, taskDateLabel;
import '../../theme.dart'
    show
        EmptyState,
        accent,
        burgundy,
        danger,
        faint,
        ink,
        muted,
        palette,
        roseWash;
import '../../l10n/l10n.dart';

class TaskOutline extends StatefulWidget {
  const TaskOutline({
    super.key,
    required this.entries,
    required this.onToggle,
    required this.onEdit,
    required this.busy,
    this.onDelete,
    this.searchQuery = '',
    this.onListChanged,
    this.selection = const {},
    this.onSelect,
    this.animateCompletion = false,
  });
  final List<OutlineEntry> entries;
  final ValueChanged<TodoTask> onToggle, onEdit;
  final ValueChanged<TodoTask>? onDelete;
  final bool busy;
  final String searchQuery;
  final ValueChanged<String>? onListChanged;

  /// Tasks picked for a batch change. While any are picked, a tap picks or
  /// drops a task instead of opening it.
  final Set<TodoTask> selection;

  /// Picks or drops a task; a long press starts picking.
  final ValueChanged<TodoTask>? onSelect;

  /// Finished tasks leave this view: a tick pops the task and slides it off
  /// to the right before the next one moves up.
  final bool animateCompletion;

  @override
  State<TaskOutline> createState() => _TaskOutlineState();
}

class _TaskOutlineState extends State<TaskOutline> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  final _rowKeys = <String, GlobalKey>{};
  final _keyIds = <Key, String>{};
  final _rowLists = <String, String>{};
  String? _reportedList;
  bool _reportScheduled = false;
  final Set<String> _collapsed = {};
  final Set<String> _searchCollapsed = {};

  /// Rows on their way out after a tick, by row id. `true` once the row has
  /// gone and only waits for the file to drop the task.
  final Map<String, bool> _leaving = {};
  final Map<String, Timer> _fallbacks = {};
  static String _taskId(TodoTask task) => 'task:${task.line}:${task.title}';

  void _complete(TodoTask task) {
    if (widget.busy) return;
    if (task.done ||
        !widget.animateCompletion ||
        MediaQuery.disableAnimationsOf(context)) {
      widget.onToggle(task);
      return;
    }
    setState(() => _leaving[_taskId(task)] = false);
  }

  /// The row has left the screen: now change the file.
  void _gone(TodoTask task) {
    final id = _taskId(task);
    if (!mounted || !_leaving.containsKey(id)) return;
    setState(() => _leaving[id] = true);
    widget.onToggle(task);
    // If the file never takes the change, show the task again.
    _fallbacks.remove(id)?.cancel();
    _fallbacks[id] = Timer(const Duration(seconds: 4), () {
      _fallbacks.remove(id);
      if (mounted && _leaving.remove(id) != null) setState(() {});
    });
  }

  Set<String> get collapsed =>
      widget.searchQuery.trim().isEmpty ? _collapsed : _searchCollapsed;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_scheduleListReport);
  }

  @override
  void dispose() {
    for (final timer in _fallbacks.values) {
      timer.cancel();
    }
    _scroll.dispose();
    super.dispose();
  }

  void _scheduleListReport() {
    if (_reportScheduled || !mounted || widget.onListChanged == null) return;
    _reportScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reportScheduled = false;
      if (!mounted) return;
      final viewport = _viewport.currentContext?.findRenderObject();
      if (viewport is! RenderBox || !viewport.hasSize) return;
      final positions = <(double, double, String)>[];
      for (final entry in _rowKeys.entries) {
        final box = entry.value.currentContext?.findRenderObject();
        if (box is! RenderBox || !box.attached || !box.hasSize) continue;
        final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
        final bottom = top + box.size.height;
        final list = _rowLists[entry.key];
        if (list != null && bottom > .5 && top < viewport.size.height) {
          positions.add((top, bottom, list));
        }
      }
      if (positions.isEmpty) return;
      positions.sort((a, b) => a.$1.compareTo(b.$1));
      final atBottom =
          _scroll.hasClients &&
          _scroll.position.pixels > .5 &&
          _scroll.position.extentAfter < 1;
      final list = atBottom ? positions.last.$3 : positions.first.$3;
      if (list != _reportedList) {
        _reportedList = list;
        widget.onListChanged?.call(list);
      }
    });
  }

  @override
  void didUpdateWidget(TaskOutline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != oldWidget.searchQuery) _searchCollapsed.clear();
    final present = {
      for (final row in widget.entries.whereType<OutlineTask>())
        if (!row.task.done) _taskId(row.task),
    };
    _leaving.removeWhere(
      (id, gone) =>
          !present.contains(id) || (gone && oldWidget.busy && !widget.busy),
    );
    _fallbacks.removeWhere((id, timer) {
      if (_leaving.containsKey(id)) return false;
      timer.cancel();
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return widget.searchQuery.trim().isEmpty
          ? EmptyState(icon: Icons.task_alt, title: tr.tasksNoTasksInThisView)
          : EmptyState(
              icon: Icons.search_off,
              title: tr.tasksNoMatchingTasks,
              detail: tr.tasksSearchLooksAtTaskTitlesAnd,
            );
    }
    final visible = <OutlineEntry>[];
    int? hiddenLevel;
    for (final entry in widget.entries) {
      if (entry is OutlineHeading) {
        if (hiddenLevel != null && entry.level > hiddenLevel) continue;
        hiddenLevel = null;
        visible.add(entry);
        if (collapsed.contains(entry.id)) hiddenLevel = entry.level;
      } else if (hiddenLevel == null) {
        visible.add(entry);
      }
    }
    String id(OutlineEntry row) => switch (row) {
      OutlineHeading h => 'heading:${h.id}',
      OutlineTask t => _taskId(t.task),
    };
    final indexes = <String, int>{};
    var currentList = '';
    _rowLists.clear();
    for (var i = 0; i < visible.length; i++) {
      final row = visible[i];
      if (row is OutlineHeading && row.level == 0) currentList = row.title;
      if (row is OutlineTask) currentList = row.task.group.list;
      indexes[id(row)] = i;
      _rowLists[id(row)] = currentList;
    }
    _rowKeys.removeWhere((key, _) => !indexes.containsKey(key));
    _keyIds.removeWhere((_, id) => !indexes.containsKey(id));
    _scheduleListReport();
    return ListView.builder(
      key: _viewport,
      controller: _scroll,
      padding: const EdgeInsets.only(top: 6, bottom: 96),
      itemCount: visible.length,
      findChildIndexCallback: (key) {
        return indexes[_keyIds[key]];
      },
      itemBuilder: (context, i) {
        final rowId = id(visible[i]);
        final key = _rowKeys.putIfAbsent(rowId, GlobalKey.new);
        _keyIds[key] = rowId;
        return KeyedSubtree(
          key: key,
          child: switch (visible[i]) {
            OutlineHeading heading => headingRow(heading),
            OutlineTask row => taskRow(row),
          },
        );
      },
    );
  }

  Widget headingRow(OutlineHeading heading) {
    const sizes = [26.0, 19.0, 16.5, 14.5];
    return Semantics(
      header: true,
      button: true,
      expanded: !collapsed.contains(heading.id),
      child: Padding(
        key: ValueKey('heading-${heading.level}-${heading.title}'),
        padding: EdgeInsets.fromLTRB(
          heading.level == 0 ? 0 : (heading.level - 1) * 12,
          heading.level == 0
              ? 14
              : heading.level == 1
              ? 7
              : 1,
          0,
          heading.level == 0 ? 5 : 1,
        ),
        child: Tooltip(
          message: collapsed.contains(heading.id)
              ? tr.moveTreeExpand(name: heading.title)
              : tr.moveTreeCollapse(name: heading.title),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() {
              if (!collapsed.add(heading.id)) collapsed.remove(heading.id);
            }),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: heading.level == 0 ? 42 : 32,
              ),
              child: Row(
                children: [
                  Icon(
                    collapsed.contains(heading.id)
                        ? Icons.chevron_right
                        : Icons.expand_more,
                    size: 22,
                    color: accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      heading.title,
                      style: TextStyle(
                        fontSize: sizes[heading.level],
                        height: 1.25,
                        fontWeight: heading.level == 0
                            ? FontWeight.w800
                            : heading.level == 3
                            ? FontWeight.w600
                            : FontWeight.w700,
                        color: heading.level == 0 ? burgundy : ink,
                        letterSpacing: heading.level == 0 ? -.6 : 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget taskRow(OutlineTask row) {
    final task = row.task;
    final leaving = _leaving[_taskId(task)];
    if (leaving == true) return const SizedBox.shrink();
    final done = task.done || leaving != null;
    final selecting = widget.selection.isNotEmpty;
    final selected = widget.selection.contains(task);
    final small = task.waiting || row.contextOnly;
    final due = task.dueDate;
    final overdue = !done && due != null && due.isBefore(DateTime.now());
    final crossGroup = task.parent != null && task.parent!.group != task.group;
    final metadata = <String>[
      if (task.due != null)
        overdue
            ? tr.taskOverdueDate(date: taskDateLabel(task.due!))
            : tr.taskDueDate(date: taskDateLabel(task.due!)),
      if (task.warning != null) task.warning!,
      if (task.parent != null && (crossGroup || task.waiting))
        tr.tasksAfter(title: task.parent!.title),
      if (task.notify != null)
        tr.tasksReminderDated(date: taskDateLabel(task.notify!)),
    ];
    final headingIndent = task.group.headings.length > 1
        ? (task.group.headings.length - 1) * 12.0
        : 0.0;
    final radius = BorderRadius.circular(small ? 14 : 20);
    const swipeLabel = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w800,
    );
    Widget swipeBackground(
      Color color,
      IconData icon,
      String label,
      bool left,
    ) => Container(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: left ? Alignment.centerLeft : Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!left) Text(label, style: swipeLabel),
          if (!left) const SizedBox(width: 8),
          Icon(icon, color: Colors.white, size: 20),
          if (left) const SizedBox(width: 8),
          if (left) Text(label, style: swipeLabel),
        ],
      ),
    );
    final card = Material(
      key: ValueKey('task-card-${task.line}'),
      color: selected
          ? roseWash
          : small
          ? palette.smallRow
          : palette.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected
              ? accent
              : small
              ? Colors.transparent
              : palette.cardBorder,
          width: selected ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: CompletionSweep(
        key: ValueKey('sweep-${task.line}-${task.title}'),
        done: task.done,
        child: InkWell(
          onTap: widget.busy || leaving != null
              ? null
              : selecting
              ? () => widget.onSelect?.call(task)
              : () => widget.onEdit(task),
          onLongPress: widget.busy || leaving != null || widget.onSelect == null
              ? null
              : () => widget.onSelect!(task),
          child: Padding(
            padding: EdgeInsets.fromLTRB(6, small ? 3 : 10, 16, small ? 3 : 10),
            child: _taskContent(
              row,
              small,
              metadata,
              overdue,
              done: done,
              selecting: selecting,
              selected: selected,
            ),
          ),
        ),
      ),
    );
    final padding = EdgeInsets.only(
      left: headingIndent + row.depth.clamp(0, 4) * 18,
      bottom: small ? 6 : 10,
    );
    if (leaving != null) {
      return _LeavingTask(
        key: ValueKey('leaving-${task.line}'),
        onGone: () => _gone(task),
        child: Padding(padding: padding, child: card),
      );
    }
    return Padding(
      key: ValueKey('task-${task.line}'),
      padding: padding,
      child: widget.busy || selecting
          ? card
          : ClipRRect(
              borderRadius: radius,
              child: Dismissible(
                key: ValueKey('swipe-${task.line}-${task.title}'),
                direction: widget.onDelete == null
                    ? (task.waiting
                          ? DismissDirection.none
                          : DismissDirection.startToEnd)
                    : (task.waiting
                          ? DismissDirection.endToStart
                          : DismissDirection.horizontal),
                dismissThresholds: const {
                  DismissDirection.startToEnd: .3,
                  DismissDirection.endToStart: .4,
                },
                background: swipeBackground(
                  accent,
                  task.done ? Icons.undo_rounded : Icons.check_rounded,
                  task.done ? tr.tasksNotDone : tr.tasksDone,
                  true,
                ),
                secondaryBackground: swipeBackground(
                  danger,
                  Icons.delete_outline_rounded,
                  tr.commonDelete,
                  false,
                ),
                // The row slides back; the file change redraws the list.
                confirmDismiss: (direction) async {
                  if (direction == DismissDirection.startToEnd) {
                    // Finished tasks leave this view: let the swipe carry
                    // the row off, then change the file.
                    if (widget.animateCompletion && !task.done) return true;
                    widget.onToggle(task);
                  } else {
                    widget.onDelete?.call(task);
                  }
                  return false;
                },
                onDismissed: (_) {
                  setState(() => _leaving[_taskId(task)] = false);
                  _gone(task);
                },
                child: card,
              ),
            ),
    );
  }

  Widget _taskContent(
    OutlineTask row,
    bool small,
    List<String> metadata,
    bool overdue, {
    required bool done,
    required bool selecting,
    required bool selected,
  }) {
    final task = row.task;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 40,
          height: small ? 30 : 34,
          child: selecting
              ? Semantics(
                  checked: selected,
                  label: selected ? tr.commonUnselect : tr.commonSelect,
                  child: InkResponse(
                    radius: 20,
                    onTap: () => widget.onSelect?.call(task),
                    child: Center(
                      child: _SelectMark(
                        selected: selected,
                        size: small ? 17 : 21,
                      ),
                    ),
                  ),
                )
              : task.waiting
              ? Icon(
                  Icons.subdirectory_arrow_right_rounded,
                  size: 16,
                  color: palette.off,
                )
              : Semantics(
                  checked: done,
                  label: done ? tr.tasksMarkNotDone : tr.tasksMarkDone,
                  child: InkResponse(
                    radius: 20,
                    onTap: widget.busy ? null : () => _complete(task),
                    child: Center(
                      child: TaskCheck(done: done, size: small ? 16 : 19),
                    ),
                  ),
                ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: small ? 6 : 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedDefaultTextStyle(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  style: DefaultTextStyle.of(context).style.merge(
                    TextStyle(
                      fontFamilyFallback: cjkFonts(task.title),
                      fontSize: small ? 13.5 : 16,
                      height: 1.3,
                      fontWeight: small ? FontWeight.w600 : FontWeight.w700,
                      color: small || done ? faint : ink,
                      decoration: done
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      decorationColor: faint,
                    ),
                  ),
                  child: Text(task.title),
                ),
                if (task.description.isNotEmpty && !small)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      task.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: muted,
                      ),
                    ),
                  ),
                if (metadata.isNotEmpty || task.stars > 0)
                  Padding(
                    padding: EdgeInsets.only(top: small ? 2 : 5, bottom: 2),
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      children: [
                        if (task.stars > 0)
                          Text(
                            '${'★' * task.stars.clamp(0, 10)}${task.stars > 10 ? ' +${task.stars - 10}' : ''}',
                            style: TextStyle(
                              color: starGold,
                              fontSize: small ? 10 : 11,
                            ),
                          ),
                        if (metadata.isNotEmpty)
                          Text(
                            metadata.join('   ·   '),
                            style: TextStyle(
                              fontSize: small ? 11 : 12,
                              fontWeight: FontWeight.w700,
                              color: overdue ? danger : accent,
                              height: 1.35,
                            ),
                          ),
                      ],
                    ),
                  ),
                SizedBox(height: small ? 4 : 5),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A small round check, filled in once the task is done.
class TaskCheck extends StatelessWidget {
  const TaskCheck({super.key, required this.done, required this.size});
  final bool done;
  final double size;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160),
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: done ? accent : Colors.transparent,
      border: Border.all(color: done ? accent : palette.ring, width: 1.8),
    ),
    child: done
        ? Icon(Icons.check_rounded, size: size * .72, color: palette.onAccent)
        : null,
  );
}

/// The round mark in front of a task while picking tasks.
class _SelectMark extends StatelessWidget {
  const _SelectMark({required this.selected, required this.size});
  final bool selected;
  final double size;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 140),
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: selected ? burgundy : Colors.transparent,
      border: Border.all(color: selected ? burgundy : muted, width: 2),
    ),
    child: selected
        ? Icon(Icons.check_rounded, size: size * .7, color: palette.onPrimary)
        : null,
  );
}

/// A ticked task on its way out: it pops, slides off to the right and fades,
/// then the gap closes so the next task moves up.
class _LeavingTask extends StatefulWidget {
  const _LeavingTask({super.key, required this.child, required this.onGone});
  final Widget child;
  final VoidCallback onGone;
  @override
  State<_LeavingTask> createState() => _LeavingTaskState();
}

class _LeavingTaskState extends State<_LeavingTask>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  )..forward().whenComplete(() => widget.onGone());

  Animation<T> _between<T>(Tween<T> tween, double from, double to, Curve c) =>
      tween.animate(
        CurvedAnimation(
          parent: _motion,
          curve: Interval(from, to, curve: c),
        ),
      );

  late final _pop = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 1.045,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 16,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.045,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 14,
    ),
    TweenSequenceItem(tween: ConstantTween<double>(1), weight: 70),
  ]).animate(_motion);
  late final _slide = _between(
    Tween(begin: Offset.zero, end: const Offset(1.25, 0)),
    .3,
    .78,
    Curves.easeInCubic,
  );
  late final _fade = _between(
    Tween(begin: 1.0, end: 0.0),
    .48,
    .78,
    Curves.easeIn,
  );
  late final _size = _between(
    Tween(begin: 1.0, end: 0.0),
    .72,
    1,
    Curves.easeInOut,
  );

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizeTransition(
      sizeFactor: _size,
      alignment: Alignment.topCenter,
      child: SlideTransition(
        position: _slide,
        child: FadeTransition(
          opacity: _fade,
          child: ScaleTransition(scale: _pop, child: widget.child),
        ),
      ),
    ),
  );
}
