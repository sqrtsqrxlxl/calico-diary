import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'model.dart';
import 'storage.dart';
import 'day_view.dart';
import 'color_picker.dart';
import 'theme.dart';

export 'theme.dart';

class KronoblokApp extends StatelessWidget {
  const KronoblokApp({super.key, required this.journal});
  final Journal journal;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Kronoblok',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    home: JournalHome(journal: journal),
  );
}

class JournalHome extends StatefulWidget {
  const JournalHome({super.key, required this.journal});
  final Journal journal;
  @override
  State<JournalHome> createState() => _JournalHomeState();
}

class _JournalHomeState extends State<JournalHome> with WidgetsBindingObserver {
  Journal get journal => widget.journal;
  DateTime day = calendarDay(DateTime.now());
  int page = 0;
  String? brush;
  bool erasing = false;
  bool selecting = false;
  final Set<int> selection = {};
  Timer? timer;
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    journal.addListener(_changed);
    timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!journal.busy) unawaited(_perform(journal.refresh));
      if (mounted) setState(() {});
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_perform(journal.refresh));
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    scroll.dispose();
    journal.removeListener(_changed);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _perform(Future<void> Function() action) async {
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  void _go(DateTime value) => setState(() {
    day = calendarDay(value);
    selection.clear();
    selecting = false;
    if (scroll.hasClients) scroll.jumpTo(0);
  });

  Future<void> _datePicker() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked != null) _go(picked);
  }

  Future<void> _tap(int slot) async {
    if (selecting) {
      setState(() {
        if (!selection.add(slot)) selection.remove(slot);
      });
      return;
    }
    if (erasing ||
        (brush != null && journal.state.tags[brush]?.archived == false)) {
      await _perform(() => journal.paint(day, [slot], erasing ? null : brush));
      return;
    }
    final id = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${slotTime(slot)} – ${slotTime(slot + 1)}',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  runSpacing: 10,
                  children: [
                    for (final tag in journal.state.activeTags)
                      _TagChip(
                        tag: tag,
                        selected: false,
                        onTap: () => Navigator.pop(context, tag.id),
                      ),
                    ActionChip(
                      avatar: const Icon(Icons.backspace_outlined, size: 16),
                      label: const Text('Clear'),
                      onPressed: () => Navigator.pop(context, '__clear__'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (id != null && mounted) {
      setState(() {
        erasing = id == '__clear__';
        brush = erasing ? null : id;
      });
      await _perform(() => journal.paint(day, [slot], erasing ? null : id));
    }
  }

  Future<void> _chooseBrush(String? id) async {
    setState(() {
      brush = id;
      erasing = id == null;
    });
    if (selection.isNotEmpty) {
      final slots = selection.toList();
      await _perform(() => journal.paint(day, slots, id));
      if (mounted) {
        setState(() {
          selection.clear();
          selecting = false;
        });
      }
    }
  }

  Future<void> _editTag([ActivityTag? existing]) async {
    final tag = await showDialog<ActivityTag>(
      context: context,
      builder: (_) => TagEditor(tag: existing),
    );
    if (tag != null) await _perform(() => journal.saveTag(tag));
  }

  Future<void> _settings() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => FolderSettings(journal: journal),
  );

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 740;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): () =>
            _perform(journal.undo),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1080),
                child: Column(
                  children: [
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        wide ? 36 : 20,
                        18,
                        wide ? 28 : 12,
                        10,
                      ),
                      child: Row(
                        children: [
                          const _BrandMark(),
                          const SizedBox(width: 10),
                          const Text(
                            'kronoblok',
                            style: TextStyle(
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -1,
                            ),
                          ),
                          const Spacer(),
                          if (journal.syncError != null)
                            IconButton(
                              tooltip: 'Sync unavailable',
                              onPressed: _settings,
                              icon: const Icon(
                                Icons.cloud_off_outlined,
                                color: accent,
                              ),
                            ),
                          IconButton(
                            tooltip: 'Data folder',
                            onPressed: _settings,
                            icon: const Icon(Icons.folder_outlined, size: 22),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 20),
                      child: Row(
                        children: [
                          for (var i = 0; i < 3; i++)
                            Padding(
                              padding: const EdgeInsets.only(right: 22),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => setState(() {
                                  page = i;
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        ['Day', 'Week', 'Tags'][i],
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: page == i ? ink : muted,
                                          fontWeight: page == i
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Container(
                                        width: 20,
                                        height: 3,
                                        decoration: BoxDecoration(
                                          color: page == i
                                              ? accent
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            3,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          const Spacer(),
                          if (page < 2)
                            IconButton(
                              tooltip: 'Undo',
                              onPressed: journal.canUndo
                                  ? () => _perform(journal.undo)
                                  : null,
                              icon: const Icon(Icons.undo_rounded, size: 20),
                            ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: page == 0
                          ? DayView(
                              journal: journal,
                              day: day,
                              brush: brush,
                              erasing: erasing,
                              selecting: selecting,
                              selection: selection,
                              onDayChanged: _go,
                              onTap: _tap,
                              onLongPress: (slot) => setState(() {
                                selecting = true;
                                selection.add(slot);
                              }),
                              onBrush: _chooseBrush,
                              onNewTag: () => _editTag(),
                              onToggleSelection: () => setState(() {
                                selecting = !selecting;
                                selection.clear();
                              }),
                              onRange: () => setState(() {
                                final first = selection.reduce(min),
                                    last = selection.reduce(max);
                                selection.addAll(
                                  List.generate(
                                    last - first + 1,
                                    (i) => first + i,
                                  ),
                                );
                              }),
                              onSelectAll: () => setState(() {
                                selection.addAll(List.generate(48, (i) => i));
                              }),
                            )
                          : SingleChildScrollView(
                              controller: scroll,
                              padding: EdgeInsets.fromLTRB(
                                wide ? 36 : 20,
                                26,
                                wide ? 36 : 20,
                                28,
                              ),
                              child: page == 2
                                  ? _tags(wide)
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        _dateHeader(),
                                        const SizedBox(height: 22),
                                        _week(),
                                      ],
                                    ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateHeader() {
    final same = dayKey(day) == dayKey(DateTime.now());
    final start = shiftDay(day, 1 - day.weekday);
    final end = shiftDay(start, 6);
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: _datePicker,
            borderRadius: BorderRadius.circular(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  page == 0
                      ? '${weekdays[day.weekday - 1]} · ${day.year}'
                      : '${months[start.month - 1]} ${start.year}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  page == 0
                      ? '${day.day} ${months[day.month - 1]}'
                      : '${start.day} – ${end.day} ${months[end.month - 1]}',
                  style: const TextStyle(
                    fontSize: 27,
                    height: 1.2,
                    letterSpacing: -0.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!same)
          TextButton(
            onPressed: () => _go(DateTime.now()),
            child: const Text('Today'),
          ),
        IconButton(
          tooltip: page == 0 ? 'Previous day' : 'Previous week',
          onPressed: () => _go(shiftDay(day, page == 0 ? -1 : -7)),
          icon: const Icon(Icons.chevron_left),
        ),
        IconButton(
          tooltip: page == 0 ? 'Next day' : 'Next week',
          onPressed: () => _go(shiftDay(day, page == 0 ? 1 : 7)),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }

  Widget _week() {
    final start = shiftDay(day, 1 - day.weekday);
    final totals = journal.state.totals(start, 7);
    final tracked = totals.values.fold(0, (a, b) => a + b);
    final sorted = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              hoursLabel(tracked),
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
            const Text(' / 168h', style: TextStyle(color: muted)),
          ],
        ),
        const SizedBox(height: 12),
        _Distribution(totals: totals, state: journal.state, capacity: 336),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 30,
              child: Column(
                children: [
                  const SizedBox(height: 42),
                  for (var h = 0; h < 24; h++)
                    SizedBox(
                      height: 20,
                      child: Align(
                        alignment: Alignment.topLeft,
                        child: h.isEven
                            ? Text(
                                h.toString().padLeft(2, '0'),
                                style: const TextStyle(
                                  fontSize: 9,
                                  color: muted,
                                ),
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
            for (var d = 0; d < 7; d++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: InkWell(
                    onTap: () {
                      _go(shiftDay(start, d));
                      setState(() {
                        page = 0;
                      });
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 42,
                          child: Column(
                            children: [
                              Text(
                                weekdays[d],
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: muted,
                                ),
                              ),
                              Text(
                                '${shiftDay(start, d).day}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (var slot = 0; slot < 48; slot++)
                          Container(
                            height: 8,
                            margin: const EdgeInsets.only(bottom: 2),
                            decoration: BoxDecoration(
                              color: Color(
                                journal.state
                                        .tagAt(shiftDay(start, d), slot)
                                        ?.color ??
                                    0xffe8e9e2,
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 28),
        for (final entry in sorted)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                _Dot(Color(journal.state.tags[entry.key]?.color ?? 0xff7b8995)),
                const SizedBox(width: 10),
                Text(journal.state.tags[entry.key]?.name ?? 'Unknown tag'),
                const Spacer(),
                Text(
                  hoursLabel(entry.value),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _tags(bool wide) {
    final tags = journal.state.activeTags;
    final archived = journal.state.tags.values
        .where((t) => t.archived)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Your palette',
                style: TextStyle(
                  fontSize: 27,
                  letterSpacing: -0.7,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton.filled(
              onPressed: () => _editTag(),
              tooltip: 'New tag',
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 24),
        for (final tag in tags)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: line),
            ),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              child: ListTile(
                onTap: () => _editTag(tag),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: Color(tag.color),
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                title: Text(
                  tag.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: muted,
                ),
              ),
            ),
          ),
        const SizedBox(height: 26),
        const Text(
          'STARTER SETS',
          style: TextStyle(
            fontSize: 10,
            color: muted,
            letterSpacing: 1.8,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final preset in presets.entries)
              SizedBox(
                width: wide ? 270 : double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(18),
                    side: const BorderSide(color: line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => _perform(() async {
                    await journal.addPreset(preset.key);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${preset.key} tags added')),
                      );
                    }
                  }),
                  child: Row(
                    children: [
                      Text(
                        preset.key,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      for (final tag in preset.value)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: _Dot(Color(tag.color), size: 9),
                        ),
                      const SizedBox(width: 10),
                      const Icon(Icons.add, size: 16),
                    ],
                  ),
                ),
              ),
          ],
        ),
        if (archived.isNotEmpty) ...[
          const SizedBox(height: 26),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              'Archived (${archived.length})',
              style: const TextStyle(fontSize: 13, color: muted),
            ),
            children: [
              for (final tag in archived)
                ListTile(
                  leading: _Dot(Color(tag.color)),
                  title: Text(tag.name),
                  trailing: IconButton(
                    tooltip: 'Restore tag',
                    icon: const Icon(Icons.unarchive_outlined),
                    onPressed: () => _perform(
                      () => journal.saveTag(
                        ActivityTag(
                          id: tag.id,
                          name: tag.name,
                          color: tag.color,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _Distribution extends StatelessWidget {
  const _Distribution({
    required this.totals,
    required this.state,
    required this.capacity,
  });
  final Map<String, int> totals;
  final JournalState state;
  final int capacity;
  @override
  Widget build(BuildContext context) {
    final remaining = capacity - totals.values.fold<int>(0, (a, b) => a + b);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 5,
        child: Row(
          children: [
            for (final entry in totals.entries)
              Expanded(
                flex: entry.value,
                child: ColoredBox(
                  color: Color(state.tags[entry.key]?.color ?? 0xff7b8995),
                ),
              ),
            if (remaining > 0)
              Expanded(
                flex: remaining,
                child: const ColoredBox(color: line),
              ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.tag,
    required this.selected,
    required this.onTap,
  });
  final ActivityTag tag;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ChoiceChip(
    avatar: _Dot(Color(tag.color)),
    label: Text(tag.name),
    selected: selected,
    showCheckmark: false,
    selectedColor: Color(tag.color).withValues(alpha: 0.17),
    backgroundColor: Colors.white,
    side: BorderSide(color: selected ? Color(tag.color) : line),
    labelStyle: const TextStyle(fontSize: 12, color: ink),
    onSelected: (_) => onTap(),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
  );
}

class _Dot extends StatelessWidget {
  const _Dot(this.color, {this.size = 12});
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 24,
    height: 24,
    child: Wrap(
      spacing: 3,
      runSpacing: 3,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: i == 1 ? accent : ink,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    ),
  );
}

class TagEditor extends StatefulWidget {
  const TagEditor({super.key, this.tag});
  final ActivityTag? tag;
  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  late final name = TextEditingController(text: widget.tag?.name ?? '');
  late int color = widget.tag?.color ?? tagColors.first;
  late final hex = TextEditingController(
    text: color.toRadixString(16).substring(2).toUpperCase(),
  );
  late HSLColor hsl = HSLColor.fromColor(Color(color));
  String? error;

  void _setColor(int next, {bool updateHex = true}) {
    final converted = HSLColor.fromColor(Color(next));
    setState(() {
      color = next;
      hsl = converted.saturation == 0 ? converted.withHue(hsl.hue) : converted;
      if (updateHex) {
        hex.text = next.toRadixString(16).substring(2).toUpperCase();
      }
      error = null;
    });
  }

  void _setHsl(HSLColor next) => setState(() {
    hsl = next;
    color = next.toColor().toARGB32();
    hex.text = color.toRadixString(16).substring(2).toUpperCase();
    error = null;
  });

  @override
  void dispose() {
    name.dispose();
    hex.dispose();
    super.dispose();
  }

  void _save({bool archive = false}) {
    final parsed = int.tryParse(hex.text.replaceAll('#', ''), radix: 16);
    if (name.text.trim().isEmpty) {
      setState(() {
        error = 'Enter a name';
      });
      return;
    }
    if (parsed == null || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex.text)) {
      setState(() {
        error = 'Use a six-digit hex color';
      });
      return;
    }
    Navigator.pop(
      context,
      ActivityTag(
        id: widget.tag?.id ?? newId(),
        name: name.text.trim(),
        color: 0xff000000 | parsed,
        archived: archive,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.tag == null ? 'New tag' : 'Edit tag'),
    content: SizedBox(
      width: 340,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: widget.tag == null,
              maxLength: 40,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Name',
                counterText: '',
              ),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 20),
            HslColorPicker(value: hsl, onChanged: _setHsl),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  key: const ValueKey('selected-color-preview'),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Color(color),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: line),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: hex,
                    maxLength: 6,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9a-fA-F]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Hex color',
                      prefixText: '#',
                      counterText: '',
                    ),
                    onChanged: (value) {
                      final parsed = int.tryParse(value, radix: 16);
                      if (parsed != null && value.length == 6) {
                        _setColor(0xff000000 | parsed, updateHex: false);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('Presets', style: TextStyle(fontSize: 14)),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final swatch in tagColors)
                        Semantics(
                          label:
                              'Color ${swatch.toRadixString(16).substring(2)}',
                          button: true,
                          selected: swatch == color,
                          child: InkWell(
                            onTap: () => _setColor(swatch),
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Color(swatch),
                                shape: BoxShape.circle,
                              ),
                              child: color == swatch
                                  ? Icon(
                                      Icons.check,
                                      size: 17,
                                      color:
                                          Color(swatch).computeLuminance() >
                                              0.42
                                          ? ink
                                          : Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(error!, style: const TextStyle(color: accent)),
              ),
          ],
        ),
      ),
    ),
    actions: [
      if (widget.tag != null)
        TextButton(
          onPressed: () => _save(archive: true),
          child: const Text('Archive'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}

class FolderSettings extends StatefulWidget {
  const FolderSettings({super.key, required this.journal});
  final Journal journal;
  @override
  State<FolderSettings> createState() => _FolderSettingsState();
}

class _FolderSettingsState extends State<FolderSettings> {
  bool working = false;
  String? error;
  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      working = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          working = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.journal,
    builder: (context, _) {
      final journal = widget.journal;
      return SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Data folder',
                  style: TextStyle(fontSize: 25, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Icon(
                      journal.syncError != null
                          ? Icons.cloud_off_outlined
                          : journal.sharedPath == null
                          ? Icons.phone_android_outlined
                          : Icons.check_circle_outline,
                      size: 20,
                      color: muted,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      journal.busy
                          ? 'Syncing…'
                          : journal.syncError != null
                          ? 'Sync unavailable'
                          : journal.sharedPath == null
                          ? 'Local only'
                          : 'Folder connected',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (journal.sharedPath != null)
                  SelectableText(
                    journal.sharedPath!,
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                if (journal.local is DiskFolder) ...[
                  const SizedBox(height: 20),
                  const Text(
                    'LOCAL COPY',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.4,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  SelectableText(
                    (journal.local as DiskFolder).directory.parent.path,
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                ],
                if (error != null || journal.syncError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Text(
                      error ?? journal.syncError!,
                      style: const TextStyle(fontSize: 12, color: accent),
                    ),
                  ),
                const SizedBox(height: 26),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    FilledButton.icon(
                      onPressed: working
                          ? null
                          : () => _run(() async {
                              final path = await journal.pickFolder();
                              if (path != null) await journal.connect(path);
                            }),
                      icon: const Icon(Icons.folder_open, size: 18),
                      label: Text(
                        journal.sharedPath == null
                            ? 'Choose folder'
                            : 'Change folder',
                      ),
                    ),
                    if (journal.sharedPath != null)
                      OutlinedButton.icon(
                        onPressed: working ? null : () => _run(journal.refresh),
                        icon: const Icon(Icons.sync, size: 18),
                        label: const Text('Refresh'),
                      ),
                    if (journal.sharedPath != null)
                      TextButton(
                        onPressed: working
                            ? null
                            : () => _run(journal.disconnect),
                        child: const Text('Disconnect'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
