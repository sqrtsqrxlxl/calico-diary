import 'package:flutter/material.dart';
import 'document.dart';
import 'outline.dart';
import 'completion_sweep.dart';
import 'task_editor.dart' show starGold;

class TaskOutline extends StatefulWidget {
  const TaskOutline({
    super.key,
    required this.entries,
    required this.onToggle,
    required this.onEdit,
    required this.busy,
    this.searchQuery = '',
    this.onListChanged,
  });
  final List<OutlineEntry> entries;
  final ValueChanged<TodoTask> onToggle, onEdit;
  final bool busy;
  final String searchQuery;
  final ValueChanged<String>? onListChanged;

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
  Set<String> get collapsed =>
      widget.searchQuery.trim().isEmpty ? _collapsed : _searchCollapsed;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_scheduleListReport);
  }

  @override
  void dispose() {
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
  }

  @override
  Widget build(BuildContext context) {
    if (widget.entries.isEmpty) {
      return Center(
        child: Text(
          widget.searchQuery.trim().isEmpty
              ? 'No tasks in this view.'
              : 'No matching tasks.',
          style: const TextStyle(color: Color(0xFF7A827A)),
        ),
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
      OutlineTask t => 'task:${t.task.line}:${t.task.title}',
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
      padding: const EdgeInsets.only(bottom: 24),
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
            OutlineTask row => CompletionSweep(
              key: ValueKey('sweep-${row.task.line}-${row.task.title}'),
              done: row.task.done,
              child: taskRow(row),
            ),
          },
        );
      },
    );
  }

  Widget headingRow(OutlineHeading heading) {
    const sizes = [32.0, 22.0, 18.0, 15.0];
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
          message:
              '${collapsed.contains(heading.id) ? 'Expand' : 'Collapse'} ${heading.title}',
          child: InkWell(
            borderRadius: BorderRadius.circular(6),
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
                    color: const Color(0xFF7A827A),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      heading.title,
                      style: TextStyle(
                        fontSize: sizes[heading.level],
                        height: 1.25,
                        fontWeight: heading.level == 0
                            ? FontWeight.w700
                            : heading.level == 3
                            ? FontWeight.w400
                            : FontWeight.w500,
                        color: const Color(0xFF283A35),
                        letterSpacing: heading.level == 0 ? -.7 : 0,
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
    final small = task.waiting || row.contextOnly;
    final due = task.dueDate;
    final overdue = !task.done && due != null && due.isBefore(DateTime.now());
    final crossGroup = task.parent != null && task.parent!.group != task.group;
    final metadata = <String>[
      if (task.due != null) '${overdue ? 'Overdue' : 'Due'} · ${task.due}',
      if (task.warning != null) task.warning!,
      if (task.parent != null && (crossGroup || task.waiting))
        'After ${task.parent!.title}',
      if (task.notify != null) 'Reminder · ${task.notify}',
    ];
    final headingIndent = task.group.headings.length > 1
        ? (task.group.headings.length - 1) * 12.0
        : 0.0;
    return Padding(
      key: ValueKey('task-${task.line}'),
      padding: EdgeInsets.only(
        left: headingIndent + row.depth.clamp(0, 4) * 18,
        bottom: small ? 3 : 6,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: small ? const Color(0xFFF0F2EB) : Colors.white,
          borderRadius: BorderRadius.circular(small ? 7 : 11),
          border: Border.all(color: const Color(0xFFE3E7DD)),
        ),
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: small ? 0 : 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (task.waiting)
              const SizedBox(
                width: 40,
                height: 32,
                child: Icon(
                  Icons.subdirectory_arrow_right,
                  size: 16,
                  color: Color(0xFF879086),
                ),
              )
            else
              SizedBox(
                width: 40,
                height: small ? 32 : 40,
                child: Checkbox(
                  value: task.done,
                  shape: const CircleBorder(),
                  onChanged: widget.busy ? null : (_) => widget.onToggle(task),
                ),
              ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: small ? 5 : 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      style: TextStyle(
                        fontSize: small ? 12 : 15,
                        height: 1.35,
                        color: small || task.done
                            ? const Color(0xFF778075)
                            : const Color(0xFF283A35),
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                      child: Text(task.title),
                    ),
                    if (metadata.isNotEmpty || task.stars > 0)
                      Padding(
                        padding: EdgeInsets.only(top: small ? 2 : 5),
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
                                  fontSize: small ? 10 : 11,
                                  color: overdue
                                      ? const Color(0xFFA54836)
                                      : const Color(0xFF7A827A),
                                  height: 1.35,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            IconButton(
              tooltip: 'Edit task',
              onPressed: widget.busy ? null : () => widget.onEdit(task),
              constraints: const BoxConstraints.tightFor(width: 32, height: 32),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.edit_outlined,
                size: small ? 14 : 16,
                color: const Color(0xFF879086),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
