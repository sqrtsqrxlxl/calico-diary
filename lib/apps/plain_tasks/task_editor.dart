import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'document.dart';
import 'section_tree.dart';

const starGold = Color(0xFFB1852D);

class TaskValues {
  TaskValues(
    this.title,
    this.due,
    this.notify,
    this.stars,
    this.group,
    this.document,
  );
  final String title, due, notify;
  final int stars;
  final TaskGroup? group;
  final TodoDocument document;
}

class TaskEditor extends StatefulWidget {
  const TaskEditor({
    super.key,
    required this.document,
    required this.onSave,
    this.task,
    this.initialGroup,
    required this.error,
  });
  final TodoDocument document;
  final TodoTask? task;
  final TaskGroup? initialGroup;
  final Future<bool> Function(TaskValues) onSave;
  final String? Function() error;
  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  late final TextEditingController title, due, reminder;
  late int stars;
  TaskGroup? group;
  late TodoDocument document;
  String? validation;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    document = widget.document;
    title = TextEditingController(text: widget.task?.title ?? '');
    due = TextEditingController(text: widget.task?.due ?? '');
    reminder = TextEditingController(text: widget.task?.notify ?? '');
    stars = widget.task?.stars ?? 0;
    group =
        widget.task?.group ??
        widget.initialGroup ??
        widget.document.groups.lastOrNull;
  }

  @override
  void dispose() {
    title.dispose();
    due.dispose();
    reminder.dispose();
    super.dispose();
  }

  Future<void> pickDate(TextEditingController field, String label) async {
    final initial = (parseTaskDate(field.text) ?? DateTime.now()).toLocal();
    final date = await showDatePicker(
      context: context,
      helpText: label,
      initialDate: initial,
      firstDate: DateTime(math.min(1900, initial.year)),
      lastDate: DateTime(math.max(2200, initial.year), 12, 31),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      helpText: '$label time',
      initialTime: field.text.isEmpty
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final value = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    String two(int n) => n.toString().padLeft(2, '0');
    final offset = value.timeZoneOffset;
    setState(
      () => field.text =
          '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:00 GMT${offset.isNegative ? '-' : '+'}${offset.inHours.abs()}:${two(offset.inMinutes.abs() % 60)}',
    );
  }

  Widget dateField(TextEditingController field, String label, String key) =>
      TextField(
        key: ValueKey(key),
        controller: field,
        readOnly: true,
        onTap: saving ? null : () => pickDate(field, label),
        decoration: InputDecoration(
          labelText: '$label · optional',
          helperText: key == 'task-reminder'
              ? 'Time is saved; system notifications are not enabled yet.'
              : null,
          helperMaxLines: 2,
          hintText: 'Select date and time',
          prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
          suffixIcon: field.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Clear $label',
                  onPressed: saving ? null : () => setState(field.clear),
                  icon: const Icon(Icons.close, size: 17),
                ),
        ),
      );

  Future<void> chooseSection() async {
    final selected = await showDialog<TaskGroup>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose section'),
        content: SizedBox(
          width: 440,
          height: 360,
          child: SectionTree(
            document: document,
            selected: group?.address,
            onSelected: (node) => Navigator.pop(context, node.group),
            onAdd: (node) async {
              final created = await createCategory(parent: node.group);
              if (created != null && context.mounted) {
                Navigator.pop(context, created);
              }
            },
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              final created = await createCategory();
              if (created != null && context.mounted) {
                Navigator.pop(context, created);
              }
            },
            icon: const Icon(Icons.create_new_folder_outlined, size: 17),
            label: const Text('New list'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (selected != null && mounted) setState(() => group = selected);
  }

  Future<TaskGroup?> createCategory({TaskGroup? parent}) async {
    final name = TextEditingController();
    String? error;
    final label = parent == null
        ? 'New list'
        : parent.headings.isEmpty
        ? 'New section'
        : 'New subheading';
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(label),
          content: TextField(
            key: const ValueKey('category-name'),
            controller: name,
            autofocus: true,
            decoration: InputDecoration(labelText: 'Name', errorText: error),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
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
                Navigator.pop(dialog, title);
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    name.dispose();
    if (value == null || !mounted) return null;
    document = TodoDocument.parse(document.addCategory(value, parent: parent));
    return document.groups
        .where(
          (g) => parent == null
              ? g.list == value && g.headings.isEmpty
              : g.list == parent.list &&
                    g.headings.length == parent.headings.length + 1 &&
                    g.address.startsWith('${parent.address}/') &&
                    g.headings.last == value,
        )
        .lastOrNull;
  }

  Future<void> save() async {
    if (title.text.trim().isEmpty || title.text.contains(RegExp(r'[;\r\n]'))) {
      setState(
        () => validation = 'Enter a title without semicolons or line breaks.',
      );
      return;
    }
    setState(() {
      saving = true;
      validation = null;
    });
    final saved = await widget.onSave(
      TaskValues(
        title.text.trim(),
        due.text,
        reminder.text,
        stars,
        group,
        document,
      ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context);
    } else {
      setState(() {
        saving = false;
        validation = widget.error() ?? 'Could not save. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.task == null ? 'Add task' : 'Edit task'),
    scrollable: true,
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('task-title'),
            controller: title,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Title',
              errorText: validation,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.task == null || document.groups.isNotEmpty)
            OutlinedButton.icon(
              key: const ValueKey('task-section'),
              onPressed: widget.task == null && !saving ? chooseSection : null,
              icon: const Icon(Icons.folder_outlined, size: 17),
              label: Text(
                group?.label ?? 'Choose section',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const SizedBox(height: 12),
          dateField(due, 'Due', 'task-due'),
          const SizedBox(height: 12),
          dateField(reminder, 'Reminder', 'task-reminder'),
          const SizedBox(height: 10),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              const Text('Stars'),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i stars',
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 40,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: saving
                          ? null
                          : () => setState(() => stars = stars == i ? 0 : i),
                      icon: Icon(
                        stars >= i
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        size: 22,
                        color: starGold,
                      ),
                    ),
                ],
              ),
              if (stars > 5)
                Text('$stars stars', style: const TextStyle(color: starGold)),
            ],
          ),
          if (widget.task?.deferred ?? false)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'After ${widget.task!.parent?.title ?? 'unresolved parent'}',
                style: const TextStyle(color: Color(0xFF7A827A), fontSize: 12),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(widget.task == null ? 'Add task' : 'Save changes'),
      ),
    ],
  );
}
