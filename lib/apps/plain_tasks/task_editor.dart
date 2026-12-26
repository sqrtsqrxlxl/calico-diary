import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'document.dart';
import 'section_tree.dart';
import '../../calendar.dart' show LocalClock;
import '../../cities.dart' show utcLabel;
import '../../theme.dart' show muted, shortDateWithWeekday, tr;

const starGold = Color(0xffc49a5a);

/// Shows a stored task date the way a person would say it: "Today, 16:30",
/// "Tue 3 Nov, 12:23". Text that is not a date is returned unchanged. A date
/// set in another time zone stays in it: "Tue 3 Nov, 12:23, UTC+9".
String taskDateLabel(
  String raw, {
  DateTime? now,
  LocalClock clock = const LocalClock(),
}) {
  final parsed = _wall(raw, clock);
  if (parsed == null) return raw;
  final away = _awayOffset(raw, clock);
  final label = _dayAndTime(
    parsed,
    now ??
        (away == null
            ? clock.local(clock.now())
            : clock.now().toUtc().add(Duration(minutes: away))),
  );
  return away == null
      ? label
      : tr.travelInZone(place: label, zone: utcLabel(away));
}

/// The offset a date was set with, where the clocks here have another.
int? _awayOffset(String raw, LocalClock clock) {
  final at = parseTaskDate(raw), offset = taskOffset(raw);
  return at == null || offset == null || offset == clock.offsetAt(at)
      ? null
      : offset;
}

/// The date and time on the wall where it was set.
DateTime? _wall(String raw, LocalClock clock) {
  final at = parseTaskDate(raw), away = _awayOffset(raw, clock);
  if (at == null) return null;
  return away == null
      ? clock.local(at)
      : at.toUtc().add(Duration(minutes: away));
}

String _dayAndTime(DateTime parsed, DateTime today) {
  final days =
      DateTime(
        parsed.year,
        parsed.month,
        parsed.day,
      ).difference(DateTime(today.year, today.month, today.day)).inHours /
      24;

  final day = switch (days.round()) {
    0 => tr.commonToday,
    1 => tr.commonTomorrow,
    -1 => tr.commonYesterday,
    _ => shortDateWithWeekday(parsed, now: today),
  };
  String two(int n) => n.toString().padLeft(2, '0');
  return parsed.hour == 0 && parsed.minute == 0
      ? day
      : tr.daymarkTime(
          date: day,
          time: '${two(parsed.hour)}:${two(parsed.minute)}',
        );
}

class TaskValues {
  TaskValues(
    this.title,
    this.due,
    this.notify,
    this.stars,
    this.group,
    this.document, {
    this.description = '',
  });
  final String title, due, notify, description;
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
  late final TextEditingController title, description, dueText, reminderText;
  // The dates as they are written to the file; the fields show a readable
  // form of them.
  late String due, reminder;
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
    description = TextEditingController(text: widget.task?.description ?? '');
    due = widget.task?.due ?? '';
    reminder = widget.task?.notify ?? '';
    dueText = TextEditingController(text: taskDateLabel(due));
    reminderText = TextEditingController(text: taskDateLabel(reminder));
    stars = widget.task?.stars ?? 0;
    group =
        widget.task?.group ??
        widget.initialGroup ??
        widget.document.groups.lastOrNull;
  }

  @override
  void dispose() {
    title.dispose();
    description.dispose();
    dueText.dispose();
    reminderText.dispose();
    super.dispose();
  }

  void setDate(bool isDue, String value) => setState(() {
    if (isDue) {
      due = value;
      dueText.text = taskDateLabel(value);
    } else {
      reminder = value;
      reminderText.text = taskDateLabel(value);
    }
  });

  Future<void> pickDate(bool isDue, String label) async {
    final current = isDue ? due : reminder;
    const clock = LocalClock();
    final initial = _wall(current, clock) ?? DateTime.now();
    // Changing one that was set elsewhere leaves it on that clock.
    final away = _awayOffset(current, clock);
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
      helpText: tr.tasksTime(label: label),
      initialTime: current.isEmpty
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
    final offset = away == null
        ? value.timeZoneOffset
        : Duration(minutes: away);
    setDate(
      isDue,
      '${value.year}-${two(value.month)}-${two(value.day)} ${two(value.hour)}:${two(value.minute)}:00 GMT${offset.isNegative ? '-' : '+'}${offset.inHours.abs()}:${two(offset.inMinutes.abs() % 60)}',
    );
  }

  Widget dateField(bool isDue, String label, String key) => TextField(
    key: ValueKey(key),
    controller: isDue ? dueText : reminderText,
    readOnly: true,
    onTap: saving ? null : () => pickDate(isDue, label),
    decoration: InputDecoration(
      labelText: label,
      helperText: isDue ? null : tr.tasksTheTimeIsSavedWithThe,
      helperMaxLines: 2,
      hintText: tr.commonNone,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      prefixIcon: Icon(
        isDue ? Icons.event_outlined : Icons.notifications_none,
        size: 19,
      ),
      suffixIcon: (isDue ? due : reminder).isEmpty
          ? null
          : IconButton(
              tooltip: tr.tasksClear(label: label),
              onPressed: saving ? null : () => setDate(isDue, ''),
              icon: const Icon(Icons.close, size: 17),
            ),
    ),
  );

  Future<void> chooseSection() async {
    final selected = await showDialog<TaskGroup>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr.commonChooseFolder),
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
            label: Text(tr.tasksNewList),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr.commonCancel),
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
        ? tr.tasksNewList
        : parent.headings.isEmpty
        ? tr.tasksNewFolder
        : tr.tasksNewSubfolder;
    final value = await showDialog<String>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(label),
          content: TextField(
            key: const ValueKey('category-name'),
            controller: name,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: tr.commonName,
              errorText: error,
              errorMaxLines: 2,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(tr.commonCancel),
            ),
            FilledButton(
              onPressed: () {
                final title = name.text.trim();
                if (title.isEmpty ||
                    title.contains(RegExp(r'[\r\n]')) ||
                    (parent != null && title.contains('=')) ||
                    (parent == null &&
                        (TodoDocument.parse(
                                  '$title\n',
                                ).groups.firstOrNull?.list !=
                                title ||
                            document.groups.any((g) => g.list == title)))) {
                  update(
                    () => error = parent == null
                        ? tr.tasksEnterANameThatNoOther
                        : tr.taskInvalidFolderName,
                  );
                  return;
                }
                Navigator.pop(dialog, title);
              },
              child: Text(tr.commonCreate),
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
      setState(() => validation = tr.tasksEnterATitleWithoutSemicolonsOr);
      return;
    }
    setState(() {
      saving = true;
      validation = null;
    });
    final saved = await widget.onSave(
      TaskValues(
        title.text.trim(),
        due,
        reminder,
        stars,
        group,
        document,
        description: description.text,
      ),
    );
    if (!mounted) return;
    if (saved) {
      Navigator.pop(context);
    } else {
      setState(() {
        saving = false;
        validation = widget.error() ?? tr.tasksCouldNotSavePleaseTryAgain;
      });
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.task == null ? tr.tasksAddTask : tr.tasksEditTask),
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
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.done,
            onSubmitted: saving ? null : (_) => save(),
            decoration: InputDecoration(
              labelText: tr.commonTitle,
              errorText: validation,
              errorMaxLines: 3,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('task-description'),
            controller: description,
            minLines: 2,
            maxLines: 6,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: tr.tasksDescription,
              hintText: tr.tasksNotesLinksDetails,
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          if (widget.task == null || document.groups.isNotEmpty)
            Tooltip(
              message: widget.task == null
                  ? tr.tasksWhereThisTaskGoes
                  : tr.tasksMoveThisTaskToAnotherFolder,
              child: OutlinedButton.icon(
                key: const ValueKey('task-section'),
                onPressed: saving ? null : chooseSection,
                icon: const Icon(Icons.folder_outlined, size: 17),
                label: Text(
                  group?.label ?? tr.commonChooseFolder,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          const SizedBox(height: 12),
          dateField(true, tr.tasksDue, 'task-due'),
          const SizedBox(height: 12),
          dateField(false, tr.tasksReminder, 'task-reminder'),
          const SizedBox(height: 10),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            children: [
              Text(tr.tasksStars),
              Wrap(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: tr.tasksStarCount(n: i),
                      style: IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      constraints: const BoxConstraints.tightFor(
                        width: 40,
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
                Text(
                  tr.tasksStarCount(n: stars),
                  style: const TextStyle(color: starGold),
                ),
            ],
          ),
          if (widget.task?.deferred ?? false)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                widget.task!.parent == null
                    ? tr.taskAfterUnknown
                    : tr.tasksAfter(title: widget.task!.parent!.title),
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: saving ? null : () => Navigator.pop(context),
        child: Text(tr.commonCancel),
      ),
      FilledButton(
        onPressed: saving ? null : save,
        child: Text(
          widget.task == null ? tr.tasksAddTask : tr.tasksSaveChanges,
        ),
      ),
    ],
  );
}
