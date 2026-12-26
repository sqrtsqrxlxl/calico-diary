import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'model.dart';
import 'portable.dart';
import 'storage.dart';
import 'day_view.dart';
import 'color_picker.dart';
import 'reminder_settings.dart';
import 'theme.dart';
import 'tool_page.dart' show StoredLength;

export 'theme.dart';

class KronoblokApp extends StatelessWidget {
  const KronoblokApp({super.key, required this.journal});
  final Journal journal;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Kronoblok',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    locale: language.locale,
    supportedLocales: toolboxLocales,
    localizationsDelegates: toolboxLocalizations,
    home: JournalHome(journal: journal),
  );
}

class JournalHome extends StatefulWidget {
  const JournalHome({
    super.key,
    required this.journal,
    this.onApps,
    this.onDataFolder,
    this.now = DateTime.now,
  });
  final VoidCallback? onApps;
  final VoidCallback? onDataFolder;
  final Journal journal;

  /// Replaced in tests.
  final DateTime Function() now;
  @override
  State<JournalHome> createState() => _JournalHomeState();
}

class _JournalHomeState extends State<JournalHome> with WidgetsBindingObserver {
  Journal get journal => widget.journal;
  late DateTime day = calendarDay(widget.now());

  /// What today was when [day] was last chosen.
  late DateTime _today = day;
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
      if (!journal.busy) unawaited(journal.refresh().catchError((Object _) {}));
      if (mounted) setState(() {});
    });
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(journal.refresh().catchError((Object _) {}));
      // Coming back on a later day to what was today's page. Another day that
      // was opened on purpose stays, and so does a selection.
      final today = calendarDay(widget.now());
      if (today != _today && day == _today && selection.isEmpty) _go(today);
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
        ).showSnackBar(SnackBar(content: Text(describeError(error))));
      }
    }
  }

  void _go(DateTime value) => setState(() {
    day = calendarDay(value);
    _today = calendarDay(widget.now());
    selection.clear();
    selecting = false;
    if (scroll.hasClients) scroll.jumpTo(0);
  });

  Future<void> _datePicker() async {
    final first = DateTime(2000), last = DateTime(2100, 12, 31);
    final picked = await showDatePicker(
      context: context,
      // The arrows can go past either end.
      initialDate: day.isBefore(first)
          ? first
          : day.isAfter(last)
          ? last
          : day,
      firstDate: first,
      lastDate: last,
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
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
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
                      label: Text(tr.commonClear),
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
    // Tapping the brush in hand again puts it down, so a tap on a block asks
    // which tag to use once more.
    final putDown =
        selection.isEmpty && (id == null ? erasing : !erasing && brush == id);
    setState(() {
      brush = putDown ? null : id;
      erasing = !putDown && id == null;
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
                    AppHeader(
                      title: 'Kronoblok',
                      fitTitle: true,
                      padding: EdgeInsets.fromLTRB(
                        wide ? 36 : 20,
                        14,
                        wide ? 28 : 16,
                        12,
                      ),
                      onHome: widget.onApps,
                      actions: [
                        if (journal.fileError != null)
                          PebbleButton(
                            tooltip: tr.kronoDataFileUnavailable,
                            onPressed: _settings,
                            icon: Icons.error_outline_rounded,
                          ),
                        PebbleButton(
                          tooltip: tr.commonUndo,
                          onPressed: journal.canUndo && page < 2
                              ? () => _perform(journal.undo)
                              : null,
                          icon: Icons.undo_rounded,
                        ),
                        PebbleButton(
                          tooltip: tr.commonDataFolder,
                          onPressed: widget.onDataFolder ?? _settings,
                          icon: Icons.folder_outlined,
                        ),
                        PebbleButton(
                          tooltip: tr.kronoKronoblokSettings,
                          onPressed: () => showKronoblokSettings(context),
                          icon: Icons.tune_rounded,
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 20),
                      child: PillTabs(
                        labels: [tr.kronoDay, tr.kronoWeek, tr.commonTags],
                        selected: page,
                        onSelected: (i) => setState(() {
                          page = i;
                        }),
                      ),
                    ),
                    const SizedBox(height: 6),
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
      // From the top, so the arrows stay put when the date takes two lines.
      crossAxisAlignment: CrossAxisAlignment.start,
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
                      ? '${shortWeekday(day.weekday)} · ${day.year}'
                      : monthAndYear(start),
                  style: TextStyle(
                    color: accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  page == 0 ? dayAndMonth(day) : dayRange(start, end),
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1.2,
                    letterSpacing: -0.8,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!same)
          TextButton(
            onPressed: () => _go(DateTime.now()),
            child: Text(tr.commonToday),
          ),
        PebbleButton(
          tooltip: page == 0 ? tr.kronoPreviousDay : tr.kronoPreviousWeek,
          onPressed: () => _go(shiftDay(day, page == 0 ? -1 : -7)),
          icon: Icons.chevron_left_rounded,
        ),
        PebbleButton(
          tooltip: page == 0 ? tr.kronoNextDay : tr.kronoNextWeek,
          onPressed: () => _go(shiftDay(day, page == 0 ? 1 : 7)),
          icon: Icons.chevron_right_rounded,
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
        SoftCard(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr.kronoTrackedThisWeek,
                style: TextStyle(fontSize: 13, color: muted),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      hoursLabel(tracked),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    Text(
                      ' / ${tr.sharedH(hours: '168')}',
                      style: TextStyle(
                        color: muted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _Distribution(
                totals: totals,
                state: journal.state,
                capacity: 336,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
          child: Row(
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
                                  style: TextStyle(fontSize: 9, color: muted),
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
                            height: 48,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topCenter,
                              child: Column(
                                children: [
                                  Text(
                                    shortWeekday(d + 1),
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: muted,
                                    ),
                                  ),
                                  Container(
                                    width: 26,
                                    height: 26,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color:
                                          dayKey(shiftDay(start, d)) ==
                                              dayKey(DateTime.now())
                                          ? accent
                                          : Colors.transparent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      '${shiftDay(start, d).day}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color:
                                            dayKey(shiftDay(start, d)) ==
                                                dayKey(DateTime.now())
                                            ? palette.onAccent
                                            : ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          for (var slot = 0; slot < 48; slot++)
                            Container(
                              height: 8,
                              margin: const EdgeInsets.only(bottom: 2),
                              decoration: BoxDecoration(
                                color:
                                    journal.state
                                            .tagAt(shiftDay(start, d), slot)
                                            ?.color ==
                                        null
                                    ? sand
                                    : Color(
                                        journal.state
                                            .tagAt(shiftDay(start, d), slot)!
                                            .color,
                                      ),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (sorted.isNotEmpty) ...[
          SectionLabel(tr.kronoWhereTheTimeWent),
          SoftCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            child: Column(
              children: [
                for (final entry in sorted)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        _Dot(
                          Color(
                            journal.state.tags[entry.key]?.color ?? 0xff8f7682,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            journal.state.tags[entry.key]?.name ??
                                tr.kronoUnknownTag,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          hoursLabel(entry.value),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: burgundy,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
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
            Expanded(
              child: Text(
                tr.kronoYourPalette,
                style: TextStyle(
                  fontSize: 26,
                  letterSpacing: -0.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            PebbleButton(
              onPressed: () => _editTag(),
              tooltip: tr.commonNewTag,
              icon: Icons.add_rounded,
              filled: true,
            ),
          ],
        ),
        const SizedBox(height: 24),
        for (final tag in tags)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              onTap: () => _editTag(tag),
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(tag.color),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      tag.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: muted),
                ],
              ),
            ),
          ),
        SectionLabel(
          tr.kronoStarterSets,
          padding: EdgeInsets.fromLTRB(4, 26, 4, 2),
        ),
        Padding(
          padding: EdgeInsets.only(left: 4, bottom: 14),
          child: Text(
            tr.kronoAddAReadyMadeGroupOf,
            style: TextStyle(fontSize: 13.5, color: muted),
          ),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final preset in presets.keys)
              SizedBox(
                width: wide ? 270 : double.infinity,
                child: SoftCard(
                  shadow: false,
                  color: sand,
                  padding: const EdgeInsets.all(18),
                  onTap: () => _perform(() async {
                    await journal.addPreset(preset);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          duration: noticeTime,
                          content: Text(
                            tr.kronoAddedTheTags(name: presetLabel(preset)),
                          ),
                        ),
                      );
                    }
                  }),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          presetLabel(preset),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      for (final tag in presets[preset]!)
                        Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: _Dot(Color(tag.color), size: 10),
                        ),
                      const SizedBox(width: 10),
                      Icon(Icons.add_rounded, size: 18, color: burgundy),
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
              tr.kronoArchived(n: archived.length),
              style: TextStyle(fontSize: 13, color: muted),
            ),
            children: [
              for (final tag in archived)
                ListTile(
                  leading: _Dot(Color(tag.color)),
                  title: Text(tag.name),
                  trailing: IconButton(
                    tooltip: tr.commonRestoreTag,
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
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 12,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final entry in totals.entries)
              Expanded(
                flex: entry.value,
                child: ColoredBox(
                  color: Color(state.tags[entry.key]?.color ?? 0xff8f7682),
                ),
              ),
            if (remaining > 0)
              Expanded(
                flex: remaining,
                child: ColoredBox(color: sand),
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
    backgroundColor: sand,
    side: BorderSide(color: selected ? Color(tag.color) : Colors.transparent),
    labelStyle: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: ink,
    ),
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
    onSelected: (_) => onTap(),
    shape: const StadiumBorder(),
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
        error = tr.commonEnterAName;
      });
      return;
    }
    if (parsed == null || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex.text)) {
      setState(() {
        error = tr.kronoEnterASixDigitHexColour;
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
    title: Text(widget.tag == null ? tr.commonNewTag : tr.commonEditTag),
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
              inputFormatters: const [StoredLength(40)],
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: tr.commonName,
                counterText: '',
                errorText: error == tr.commonEnterAName ? error : null,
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
                    decoration: InputDecoration(
                      labelText: tr.kronoHexColour,
                      prefixText: '#',
                      counterText: '',
                      errorText: error != null && error != tr.commonEnterAName
                          ? error
                          : null,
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
              title: Text(tr.kronoPresets, style: TextStyle(fontSize: 14)),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final swatch in tagColors)
                        Semantics(
                          label: tr.colourValue(
                            hex: swatch.toRadixString(16).substring(2),
                          ),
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
                                          ? inkOnLight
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
          ],
        ),
      ),
    ),
    actionsAlignment: widget.tag == null
        ? MainAxisAlignment.end
        : MainAxisAlignment.spaceBetween,
    actions: [
      if (widget.tag != null)
        TextButton(
          onPressed: () => _save(archive: true),
          child: Text(tr.commonArchive),
        ),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr.commonCancel),
          ),
          const SizedBox(width: 8),
          FilledButton(onPressed: _save, child: Text(tr.commonSave)),
        ],
      ),
    ],
  );
}

class FolderSettings extends StatelessWidget {
  const FolderSettings({super.key, required this.journal});
  final Journal journal;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr.commonDataFile,
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          SelectableText(journal.file.displayPath),
          if (journal.fileError != null) ...[
            const SizedBox(height: 12),
            ErrorBanner(message: journal.fileError!),
          ],
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () async {
              try {
                await journal.refresh();
              } catch (_) {}
            },
            icon: const Icon(Icons.refresh),
            label: Text(tr.commonReload),
          ),
        ],
      ),
    ),
  );
}
