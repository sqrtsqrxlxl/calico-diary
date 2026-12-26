import 'package:flutter/material.dart';
import '../../calendar.dart';
import '../../card_style.dart';
import '../../emoji_picker.dart';
import '../../model.dart' show cardColor, newId;
import '../../portable.dart';
import '../../theme.dart';
import '../../tool_page.dart';
import 'card.dart';
import 'controller.dart';
import 'model.dart';

Future<void> showDaymarkEditor(
  BuildContext context,
  DaymarkController controller, [
  Daymark? entry,
]) => showDialog<void>(
  context: context,
  builder: (_) => DaymarkEditor(controller: controller, entry: entry),
);

class DaymarkEditor extends StatefulWidget {
  const DaymarkEditor({super.key, required this.controller, this.entry});
  final DaymarkController controller;
  final Daymark? entry;
  @override
  State<DaymarkEditor> createState() => _DaymarkEditorState();
}

class _DaymarkEditorState extends State<DaymarkEditor> {
  late final Daymark? original = widget.entry;
  late final title = TextEditingController(text: original?.title ?? '');
  late String emoji = original?.emoji ?? '';
  late final note = TextEditingController(text: original?.note ?? '');
  late bool resettable = original?.resettable ?? false;

  /// Null only for something resettable that was never done.
  late DateTime? date = original == null
      ? widget.controller.clock.today()
      : original!.resettable
      ? original!.day(widget.controller.clock)
      : original!.date;
  late bool countFirstDay = original?.countFirstDay ?? false;
  late Repeat repeat = original?.repeat ?? Repeat.none;
  late int every = original?.every ?? 1;
  late Set<int> weekdays = original?.weekdays ?? const {};
  late CountStyle style = original?.style ?? CountStyle.number;
  late Afterwards afterwards = original?.afterwards ?? Afterwards.count;
  late int? color = cardColor(original?.color);
  late String? image = original?.image;

  bool saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    note.dispose();
    super.dispose();
  }

  DateTime get _today => widget.controller.clock.today();

  /// The entry as it stands in the form.
  Daymark _draft() => Daymark(
    id: original?.id ?? newId(),
    title: title.text.trim(),
    createdAt: original?.createdAt ?? stamp(widget.controller.clock.now()),
    note: note.text.trim(),
    resettable: resettable,
    date: resettable ? date : date ?? _today,
    every: repeat == Repeat.none ? 1 : every,
    weekdays: repeat == Repeat.weekly ? weekdays : const {},
    style: style,
    countFirstDay: countFirstDay,
    repeat: repeat,
    afterwards: afterwards,
    records: original?.records ?? const [],
    emoji: emoji,
    color: color,
    image: image,
    archived: original?.archived ?? false,
    extra: original?.extra ?? const {},
  );

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = describeError(e));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _save() async {
    if (title.text.trim().isEmpty) {
      setState(() => error = tr.commonEnterATitle);
      return;
    }
    await _run(() async {
      await widget.controller.save(_draft());
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _picture() => _run(() async {
    final picked = await pickImage();
    if (picked == null) return;
    final path = await widget.controller.importImage(picked);
    if (mounted) setState(() => image = path);
  });

  /// The date's own weekday is only a starting point: the first one tapped
  /// takes its place.
  void _toggleWeekday(int day) => setState(() {
    weekdays = weekdays.contains(day)
        ? weekdays.difference({day})
        : {...weekdays, day};
  });

  @override
  Widget build(BuildContext context) {
    final draft = _draft();
    final shown = weekdays.isEmpty ? {(date ?? _today).weekday} : weekdays;
    return AlertDialog(
      title: Text(
        original == null ? tr.daymarkAddDaymark : tr.daymarkEditDaymark,
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('daymark-title'),
                controller: title,
                autofocus: original == null,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
                decoration: InputDecoration(
                  labelText: tr.commonTitle,
                  labelStyle: TextStyle(fontSize: 23),
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 18),
              TextField(
                key: const ValueKey('daymark-note'),
                controller: note,
                maxLength: 300,
                minLines: 1,
                maxLines: 3,
                textCapitalization: TextCapitalization.sentences,
                style: const TextStyle(fontSize: 14.5),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  labelText: tr.tasksDescription,
                  labelStyle: TextStyle(fontSize: 14.5),
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: DateButton(
                  key: const ValueKey('daymark-date'),
                  day: date ?? _today,
                  label: date == null ? tr.daymarkNoRecordYet : null,
                  onChanged: (day) => setState(() => date = day),
                ),
              ),
              const SizedBox(height: 16),
              _SwitchRow(
                key: const ValueKey('daymark-resettable'),
                label: tr.daymarkResettable,
                value: resettable,
                onChanged: (value) => setState(() => resettable = value),
              ),
              if (!resettable) ...[
                const SizedBox(height: 26),
                FieldLabel(tr.daymarkRepeat),
                ChoiceRow<Repeat>(
                  options: {for (final r in Repeat.values) r: r.label},
                  value: repeat,
                  onChanged: (value) => setState(() {
                    if (value != repeat) every = 1;
                    repeat = value;
                  }),
                ),
                if (repeat != Repeat.none) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: tr.daymarkMoreOften,
                        onPressed: every > 1
                            ? () => setState(() => every--)
                            : null,
                        icon: const Icon(Icons.remove_rounded, size: 20),
                      ),
                      Expanded(
                        child: Text(
                          repeat.often(every),
                          key: const ValueKey('daymark-every'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: tr.daymarkLessOften,
                        onPressed: every < 999
                            ? () => setState(() => every++)
                            : null,
                        icon: const Icon(Icons.add_rounded, size: 20),
                      ),
                    ],
                  ),
                ],
                if (repeat == Repeat.weekly) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var day = 1; day <= 7; day++)
                        _Weekday(
                          day: day,
                          selected: shown.contains(day),
                          onTap: () => _toggleWeekday(day),
                        ),
                    ],
                  ),
                ],
                if (repeat == Repeat.none) ...[
                  const SizedBox(height: 30),
                  FieldLabel(tr.daymarkWhenTheDayIsOver),
                  ChoiceRow<Afterwards>(
                    options: {for (final a in Afterwards.values) a: a.label},
                    value: afterwards,
                    onChanged: (value) => setState(() => afterwards = value),
                  ),
                ],
                const SizedBox(height: 26),
                _SwitchRow(
                  key: const ValueKey('daymark-first'),
                  label: tr.daymarkCountTheFirstDay,
                  // What the switch does to this very date.
                  detail: draft.count(widget.controller.clock).text,
                  detailKey: const ValueKey('count-preview'),
                  value: countFirstDay,
                  onChanged: (value) => setState(() => countFirstDay = value),
                ),
              ],
              const SizedBox(height: 30),
              FieldLabel(tr.daymarkShowAs),
              ChoiceRow<CountStyle>(
                options: {for (final s in CountStyle.values) s: s.label},
                value: style,
                onChanged: (value) => setState(() => style = value),
              ),
              const SizedBox(height: 18),
              // Shows what each choice above does, without doing it.
              IgnorePointer(
                child: DaymarkCard(
                  entry: title.text.trim().isEmpty
                      ? Daymark.fromJson({
                          ...draft.toJson(),
                          'title': tr.commonTitle,
                        })
                      : draft,
                  controller: widget.controller,
                  onReset: resettable ? () {} : null,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: EmojiButton(
                      value: emoji,
                      onChanged: (value) => setState(() => emoji = value),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: saving ? null : _picture,
                      icon: const Icon(Icons.image_outlined, size: 19),
                      label: Text(tr.daymarkPicture),
                    ),
                  ),
                  if (image != null)
                    IconButton(
                      tooltip: tr.daymarkRemovePicture,
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => setState(() => image = null),
                    ),
                ],
              ),
              const SizedBox(height: 30),
              FieldLabel(tr.commonColour),
              ColorField(
                value: color,
                onChanged: (value) => setState(() => color = value),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    error!,
                    style: TextStyle(color: danger, fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: Text(tr.commonCancel),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: Text(tr.commonSave),
        ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    super.key,
    required this.label,
    this.detail,
    required this.value,
    required this.onChanged,
    this.detailKey,
  });
  final String label;
  final String? detail;
  final Key? detailKey;
  final bool value;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) => SwitchRow(
    onTap: () => onChanged(!value),
    child: Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: FieldLabel.style),
                if (detail != null)
                  Text(
                    detail!,
                    key: detailKey,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Switch(value: value, onChanged: onChanged),
      ],
    ),
  );
}

class _Weekday extends StatelessWidget {
  const _Weekday({
    required this.day,
    required this.selected,
    required this.onTap,
  });
  final int day;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Semantics(
    label: longWeekday(day),
    button: true,
    selected: selected,
    excludeSemantics: true,
    onTap: onTap,
    child: Tooltip(
      message: longWeekday(day),
      child: Material(
        color: selected ? burgundy : sand,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Center(
              child: Text(
                weekdayLetter(day),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: selected ? onPrimary : ink,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
