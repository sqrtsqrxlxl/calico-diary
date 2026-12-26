import 'package:flutter/material.dart';
import '../../calendar.dart';
import '../../color_picker.dart';
import '../../model.dart' show newId, tagColors;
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
  late final emoji = TextEditingController(text: original?.emoji ?? '');
  late DaymarkKind kind = original?.kind ?? DaymarkKind.date;
  late DateTime date = original?.date ?? widget.controller.clock.today();
  late bool countFirstDay = original?.countFirstDay ?? false;
  late Repeat repeat = original?.repeat ?? Repeat.none;
  late Afterwards afterwards = original?.afterwards ?? Afterwards.count;
  late int? color = original?.color;
  late String? image = original?.image;

  /// Kept apart from [color], which loses the hue of a grey.
  late HSLColor hsl = HSLColor.fromColor(Color(color ?? tagColors.first));
  bool mixing = false, saving = false;
  String? error;

  @override
  void dispose() {
    title.dispose();
    emoji.dispose();
    super.dispose();
  }

  /// The entry as it stands in the form.
  Daymark _draft() => Daymark(
    id: original?.id ?? newId(),
    title: title.text.trim(),
    createdAt: original?.createdAt ?? stamp(widget.controller.clock.now()),
    kind: kind,
    date: kind == DaymarkKind.date ? date : null,
    countFirstDay: countFirstDay,
    repeat: repeat,
    afterwards: afterwards,
    records: original?.records ?? const [],
    emoji: emoji.text,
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
      setState(() => error = 'Enter a title.');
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

  /// Keeps only the last thing typed: one emoji, however many code points.
  void _emojiChanged(String value) {
    final characters = value.trim().characters;
    final last = characters.isEmpty ? '' : characters.last;
    if (last != value) {
      emoji.value = TextEditingValue(
        text: last,
        selection: TextSelection.collapsed(offset: last.length),
      );
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDate = kind == DaymarkKind.date;
    final draft = _draft();
    return AlertDialog(
      title: Text(original == null ? 'Add daymark' : 'Edit daymark'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (original == null) ...[
                const FieldLabel('Count days'),
                ChoiceRow<DaymarkKind>(
                  options: const {
                    DaymarkKind.date: 'To or from a date',
                    DaymarkKind.last: 'Since I last did it',
                  },
                  value: kind,
                  onChanged: (value) => setState(() => kind = value),
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                key: const ValueKey('daymark-title'),
                controller: title,
                autofocus: original == null,
                maxLength: 200,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (isDate) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: DateButton(
                    key: const ValueKey('daymark-date'),
                    day: date,
                    onChanged: (day) => setState(() => date = day),
                  ),
                ),
                const SizedBox(height: 16),
                const FieldLabel('Repeat'),
                ChoiceRow<Repeat>(
                  options: {for (final r in Repeat.values) r: r.label},
                  value: repeat,
                  onChanged: (value) => setState(() => repeat = value),
                ),
                if (repeat == Repeat.none) ...[
                  const SizedBox(height: 16),
                  const FieldLabel('When the day is over'),
                  ChoiceRow<Afterwards>(
                    options: {for (final a in Afterwards.values) a: a.label},
                    value: afterwards,
                    onChanged: (value) => setState(() => afterwards = value),
                  ),
                ],
                const SizedBox(height: 12),
                MergeSemantics(
                  child: Row(
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Count the first day',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              // What the switch does to this very date.
                              Text(
                                draft.count(widget.controller.clock).text,
                                key: const ValueKey('count-preview'),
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
                      Switch(
                        value: countFirstDay,
                        onChanged: (value) =>
                            setState(() => countFirstDay = value),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              DaymarkCard(
                entry: title.text.trim().isEmpty
                    ? Daymark.fromJson({...draft.toJson(), 'title': 'Title'})
                    : draft,
                controller: widget.controller,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox(
                    width: 104,
                    child: TextField(
                      key: const ValueKey('daymark-emoji'),
                      controller: emoji,
                      onChanged: _emojiChanged,
                      style: const TextStyle(fontSize: 20),
                      decoration: const InputDecoration(labelText: 'Emoji'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: saving ? null : _picture,
                      icon: const Icon(Icons.image_outlined, size: 19),
                      label: const Text('Picture'),
                    ),
                  ),
                  if (image != null)
                    IconButton(
                      tooltip: 'Remove picture',
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => setState(() => image = null),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const FieldLabel('Colour'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _Swatch(
                    label: 'No colour',
                    selected: color == null,
                    onTap: () => setState(() {
                      color = null;
                      mixing = false;
                    }),
                  ),
                  for (final swatch in tagColors.take(12))
                    _Swatch(
                      label: 'Colour ${swatch.toRadixString(16).substring(2)}',
                      color: Color(swatch),
                      selected: color == swatch,
                      onTap: () => setState(() {
                        color = swatch;
                        hsl = HSLColor.fromColor(Color(swatch));
                      }),
                    ),
                  _Swatch(
                    label: 'Mix a colour',
                    icon: Icons.tune_rounded,
                    color: color != null && !tagColors.take(12).contains(color)
                        ? Color(color!)
                        : null,
                    selected:
                        color != null && !tagColors.take(12).contains(color),
                    onTap: () => setState(() {
                      mixing = !mixing;
                      color ??= tagColors.first;
                      hsl = HSLColor.fromColor(Color(color!));
                    }),
                  ),
                ],
              ),
              if (mixing && color != null) ...[
                const SizedBox(height: 14),
                HslColorPicker(
                  value: hsl,
                  onChanged: (value) => setState(() {
                    hsl = value;
                    color = value.toColor().toARGB32();
                  }),
                ),
              ],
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
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: saving ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.icon,
  });
  final String label;
  final Color? color;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fill = color ?? card;
    final mark = DaymarkInk.on(fill).main;
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
              border: color == null ? Border.all(color: sandDeep) : null,
            ),
            child: selected
                ? Icon(Icons.check_rounded, size: 19, color: mark)
                : icon != null
                ? Icon(icon, size: 19, color: mark)
                : null,
          ),
        ),
      ),
    );
  }
}
