import 'dart:async';
import 'package:flutter/material.dart';
import '../../calendar.dart';
import '../../cities.dart';
import '../../document_controller.dart';
import '../../journey.dart' show Place, wallSlot;
import '../../place_list.dart';
import '../../portable.dart' show describeError;
import '../../reminder.dart' show clockLabel;
import '../../theme.dart';
import '../../tool_page.dart';
import 'card.dart';
import 'controller.dart';
import 'editor.dart';
import 'model.dart';

class DaymarkHome extends StatefulWidget {
  const DaymarkHome({
    super.key,
    required this.controller,
    required this.onApps,
    required this.onDataFolder,
  });
  final DaymarkController controller;
  final VoidCallback onApps, onDataFolder;
  @override
  State<DaymarkHome> createState() => _DaymarkHomeState();
}

class _DaymarkHomeState extends State<DaymarkHome>
    with WidgetsBindingObserver, ToolPage {
  DaymarkController get model => widget.controller;
  @override
  DocumentController<Object?> get source => model;

  @override
  void initState() {
    super.initState();
    startPage();
    launchEntry.addListener(_follow);
    WidgetsBinding.instance.addPostFrameCallback((_) => _follow());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refresh();
  }

  @override
  void dispose() {
    launchEntry.removeListener(_follow);
    stopPage();
    super.dispose();
  }

  /// Opens the entry tapped on a home-screen widget.
  void _follow() {
    if (!mounted) return;
    final id = takeLaunchEntry('daymark');
    if (id == null || id.isEmpty || model.document.find(id) == null) return;
    final navigator = Navigator.of(context);
    // An open dialog may hold something half typed.
    if (topRoute(navigator) is! PageRoute) return;
    final own = ModalRoute.of(context);
    navigator.popUntil((route) => route == own);
    _open(id);
  }

  void _open(String id) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          DaymarkDetail(controller: model, id: id, onApps: widget.onApps),
    ),
  );

  void _archive() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DaymarkArchive(
        controller: model,
        onApps: widget.onApps,
        onOpen: _open,
      ),
    ),
  );

  Future<void> _add() => showDaymarkEditor(context, model);

  @override
  Widget build(BuildContext context) {
    final entries = model.active();
    final ahead = <Daymark>[], behind = <Daymark>[];
    for (final entry in entries) {
      (entry.ahead(model.clock) ? ahead : behind).add(entry);
    }
    ahead.sort((a, b) {
      final order = a.offset(model.clock)!.compareTo(b.offset(model.clock)!);
      return order != 0 ? order : a.createdAt.compareTo(b.createdAt);
    });
    // In the order they were added: resetting one must not move it.
    behind.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return ToolScaffold(
      title: 'Daymark',
      onHome: widget.onApps,
      error: model.error,
      onRetry: refresh,
      actions: [
        PebbleButton(
          tooltip: tr.commonArchive,
          onPressed: _archive,
          icon: Icons.inventory_2_outlined,
        ),
        MoreButton(
          items: [
            (tr.commonDataFolder, widget.onDataFolder),
            (tr.commonReload, refresh),
            (
              tr.commonUndo,
              model.canUndo ? () => attempt(context, model.undo) : null,
            ),
          ],
        ),
        PebbleButton(
          tooltip: tr.daymarkAddDaymark,
          onPressed: _add,
          icon: Icons.add_rounded,
          filled: true,
        ),
      ],
      child: entries.isEmpty
          ? EmptyState(
              icon: Icons.event_rounded,
              title: tr.widgetNoDaymarksYet,
              detail: tr.daymarkHowManyDaysUntilThenHow,
              action: FilledButton.icon(
                onPressed: _add,
                icon: const Icon(Icons.add, size: 18),
                label: Text(tr.daymarkAddDaymark),
              ),
            )
          : ListView(
              padding: const EdgeInsets.only(bottom: 28),
              children: [
                PillTabs(
                  labels: [for (final unit in CountUnit.values) unit.label],
                  selected: model.document.unit.index,
                  onSelected: (i) => attempt(
                    context,
                    () => model.setUnit(CountUnit.values[i]),
                  ),
                  height: 42,
                  fontSize: 13,
                ),
                for (final (label, group) in [
                  (tr.daymarkComingUp, ahead),
                  (tr.daymarkLookingBack, behind),
                ])
                  if (group.isNotEmpty) ...[
                    SectionLabel(
                      label,
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 10),
                    ),
                    for (final entry in group)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: DaymarkCard(
                          key: ValueKey('daymark-${entry.id}'),
                          entry: entry,
                          controller: model,
                          onTap: () => _open(entry.id),
                          onReset: entry.resettable
                              ? () => resetNow(context, model, entry)
                              : null,
                        ),
                      ),
                  ],
              ],
            ),
    );
  }
}

Future<void> resetNow(
  BuildContext context,
  DaymarkController model,
  Daymark entry,
) async {
  var added = false;
  if (await attempt(context, () async => added = await model.reset(entry.id)) &&
      added &&
      context.mounted) {
    offerUndo(context, model, tr.daymarkResetDone(title: entry.title));
  }
}

class DaymarkArchive extends StatelessWidget {
  const DaymarkArchive({
    super.key,
    required this.controller,
    required this.onApps,
    required this.onOpen,
  });
  final DaymarkController controller;
  final VoidCallback onApps;
  final ValueChanged<String> onOpen;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final entries = controller.archive().reversed.toList();
      return ToolScaffold(
        title: tr.commonArchive,
        onBack: () => Navigator.pop(context),
        onHome: () {
          Navigator.pop(context);
          onApps();
        },
        child: entries.isEmpty
            ? EmptyState(
                icon: Icons.inventory_2_outlined,
                title: tr.daymarkNothingArchived,
              )
            : ListView(
                padding: const EdgeInsets.only(top: 4, bottom: 28),
                children: [
                  for (final entry in entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: DaymarkCard(
                        entry: entry,
                        controller: controller,
                        onTap: () => onOpen(entry.id),
                        trailing: IconButton.filledTonal(
                          tooltip: tr.commonRestore,
                          icon: const Icon(Icons.unarchive_outlined),
                          onPressed: () =>
                              setArchived(context, controller, entry, false),
                        ),
                      ),
                    ),
                ],
              ),
      );
    },
  );
}

Future<void> setArchived(
  BuildContext context,
  DaymarkController model,
  Daymark entry,
  bool archived,
) async {
  if (await attempt(context, () => model.setArchived(entry.id, archived)) &&
      context.mounted) {
    offerUndo(
      context,
      model,
      archived
          ? tr.archivedTitle(title: entry.title)
          : tr.restoredTitle(title: entry.title),
    );
  }
}

class DaymarkDetail extends StatefulWidget {
  const DaymarkDetail({
    super.key,
    required this.controller,
    required this.id,
    required this.onApps,
  });
  final DaymarkController controller;
  final String id;
  final VoidCallback onApps;
  @override
  State<DaymarkDetail> createState() => _DaymarkDetailState();
}

class _DaymarkDetailState extends State<DaymarkDetail> {
  DaymarkController get model => widget.controller;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    model.addListener(_changed);
    // The main screen underneath rereads the file; this follows the date.
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _changed());
  }

  @override
  void dispose() {
    _timer?.cancel();
    model.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _delete(Daymark entry) async {
    final records = entry.records.length;
    if (!await confirmDelete(
      context,
      title: tr.daymarkDeleteDaymark,
      detail: records == 0
          ? tr.daymarkWillBeDeleted(title: entry.title)
          : tr.daymarkDeleteHistory(title: entry.title, n: records),
    )) {
      return;
    }
    if (!mounted) return;
    if (await attempt(context, () => model.remove(entry.id)) && mounted) {
      offerUndo(context, model, tr.daymarkDeleted(title: entry.title));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final entry = model.document.find(widget.id);
    void home() {
      Navigator.pop(context);
      widget.onApps();
    }

    if (entry == null) {
      return ToolScaffold(
        title: '',
        onBack: () => Navigator.pop(context),
        onHome: home,
        child: EmptyState(
          icon: Icons.event_busy_rounded,
          title: tr.daymarkThisDaymarkWasDeleted,
        ),
      );
    }
    final today = model.clock.today();
    final archived = entry.isArchived(today);
    return ToolScaffold(
      title: '',
      onBack: () => Navigator.pop(context),
      onHome: home,
      error: model.error,
      actions: [
        PebbleButton(
          tooltip: tr.commonEdit,
          icon: Icons.edit_outlined,
          onPressed: () => showDaymarkEditor(context, model, entry),
        ),
        MoreButton(
          items: [
            (
              archived ? tr.commonRestore : tr.commonArchive,
              () => setArchived(context, model, entry, !archived),
            ),
            (tr.commonDelete, () => _delete(entry)),
          ],
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.only(top: 4, bottom: 28),
        children: [
          _Hero(entry: entry, controller: model),
          const SizedBox(height: 14),
          if (entry.resettable)
            ..._history(entry)
          else
            ..._dateDetails(entry, today),
        ],
      ),
    );
  }

  List<Widget> _dateDetails(Daymark entry, DateTime today) {
    final reached = entry.milestoneToday(today);
    final next = entry.nextMilestone(today);
    return [
      if (reached != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: SoftCard(
            color: roseWash,
            shadow: false,
            child: Row(
              children: [
                Icon(Icons.celebration_rounded, color: accent, size: 26),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    entry.countFirstDay
                        ? tr.daymarkTodayIsDay(n: reached)
                        : tr.daymarkDaysToday(n: reached),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: burgundy,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      if (next != null)
        _Fact(
          icon: Icons.flag_rounded,
          label: tr.daymarkNextMilestone,
          value: entry.countFirstDay
              ? tr.daymarkDay(n: next.days)
              : tr.daymarkDayCount(n: next.days),
          detail: longDate(next.date),
        ),
      if (entry.repeats)
        _Fact(
          icon: Icons.repeat_rounded,
          label: tr.daymarkRepeats,
          value: entry.repeatLabel,
          detail: tr.daymarkFrom(date: plainDate(entry.date!)),
        ),
      if (entry.repeat == Repeat.none &&
          entry.afterwards == Afterwards.archive &&
          !today.isAfter(entry.date!))
        _Fact(
          icon: Icons.inventory_2_outlined,
          label: tr.daymarkWhenTheDayIsOver,
          value: tr.commonArchive,
        ),
    ];
  }

  List<Widget> _history(Daymark entry) {
    final stats = intervals(entry.records);
    final records = entry.records.toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    return [
      if (!entry.isArchived(model.clock.today()))
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: FilledButton.icon(
            onPressed: () => resetNow(context, model, entry),
            icon: const Icon(Icons.restart_alt_rounded, size: 20),
            label: Text(tr.daymarkReset),
          ),
        ),
      Row(
        children: [
          Expanded(
            child: StatTile(
              label: tr.daymarkAverageInterval,
              value: stats == null ? '–' : durationLabel(stats.average),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatTile(
              label: tr.daymarkLongestInterval,
              value: stats == null ? '–' : durationLabel(stats.longest),
            ),
          ),
        ],
      ),
      if (records.isNotEmpty) ...[
        SectionLabel(tr.commonHistory),
        SoftCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final record in records)
                _RecordRow(
                  key: ValueKey('record-${record.id}'),
                  wall: record.wall(model.clock),
                  timed: record.timed,
                  zone: switch (record.offset) {
                    final offset?
                        when offset != model.clock.offsetAt(record.at) =>
                      utcLabel(offset),
                    _ => null,
                  },
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => _RecordEditor(
                      controller: model,
                      entry: entry,
                      record: record,
                      onDeleted: () =>
                          offerUndo(context, model, tr.daymarkDeletedARecord),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ];
  }
}

/// The large card at the top of a daymark's own screen.
class _Hero extends StatelessWidget {
  const _Hero({required this.entry, required this.controller});
  final Daymark entry;
  final DaymarkController controller;
  @override
  Widget build(BuildContext context) =>
      Ticking(controller: controller, builder: _build);

  Widget _build(BuildContext context) {
    final clock = controller.clock;
    final day = entry.day(clock);
    final span = entry.style == CountStyle.number ? null : entry.span(clock);
    return DaymarkSurface(
      entry: entry,
      controller: controller,
      radius: 28,
      builder: (context, colours) => ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: entry.image == null ? 180 : 260,
          minWidth: double.infinity,
        ),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (entry.emoji.isNotEmpty) ...[
                ExcludeSemantics(
                  child: Text(
                    entry.emoji,
                    style: const TextStyle(fontSize: 40),
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Text(
                entry.title,
                style: TextStyle(
                  fontFamilyFallback: cjkFonts(entry.title),
                  fontSize: 22,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: colours.main,
                ),
              ),
              if (entry.note.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  entry.note,
                  style: TextStyle(
                    fontSize: 15.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: colours.main,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              CountText(
                count: entry.count(clock, controller.document.unit),
                colours: colours,
                size: 52,
                align: CrossAxisAlignment.start,
              ),
              if (day != null) ...[
                const SizedBox(height: 14),
                Text(
                  longDate(day),
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: colours.quiet,
                  ),
                ),
              ],
              if (span != null) ...[
                const SizedBox(height: 16),
                CountBar(
                  entry: entry,
                  controller: controller,
                  colours: colours,
                  height: 16,
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final end in [span.from, span.to])
                      Flexible(
                        child: Text(
                          plainDate(end),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: colours.quiet,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
  });
  final IconData icon;
  final String label, value;
  final String? detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: SoftCard(
      child: MergeSemantics(
        child: Row(
          children: [
            Icon(icon, size: 22, color: accent),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      style: TextStyle(fontSize: 13.5, color: muted),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    super.key,
    required this.wall,
    required this.timed,
    required this.onTap,
    this.zone,
  });
  final DateTime wall;
  final bool timed;

  /// The time zone, where it is not the one here.
  final String? zone;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    shape: const RoundedRectangleBorder(),
    contentPadding: const EdgeInsets.symmetric(horizontal: 18),
    title: Text(
      longDate(dayOf(wall)),
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
    subtitle: zone == null
        ? null
        : Text(zone!, style: TextStyle(fontSize: 13, color: muted)),
    trailing: Text(
      timed ? clockLabel(wall) : '',
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: muted,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}

class _RecordEditor extends StatefulWidget {
  const _RecordEditor({
    required this.controller,
    required this.entry,
    required this.record,
    required this.onDeleted,
  });
  final DaymarkController controller;
  final Daymark entry;
  final Occurrence record;
  final VoidCallback onDeleted;
  @override
  State<_RecordEditor> createState() => _RecordEditorState();
}

class _RecordEditorState extends State<_RecordEditor> {
  LocalClock get clock => widget.controller.clock;
  late DateTime wall = widget.record.wall(clock);

  /// It can be tomorrow's where it was done.
  late final DateTime made = dayOf(wall);

  /// The clock [wall] is on, or null for the one here.
  late Place? place = switch (widget.record.offset) {
    final offset? when offset != clock.offsetAt(widget.record.at) => Place(
      offset,
    ),
    _ => null,
  };

  int get _slot => wallSlot(wall, wall.hour * 2 + wall.minute ~/ 30);

  /// What [wall] is as an instant, and how far ahead of UTC that clock was.
  (DateTime, int) _moment() {
    final face = DateTime.utc(
      wall.year,
      wall.month,
      wall.day,
      wall.hour,
      wall.minute,
      wall.second,
      wall.millisecond,
    );
    if (place case final place?) {
      final offset = placeOn(place, _slot).offset;
      return (face.subtract(Duration(minutes: offset)), offset);
    }
    final at = clock.instantOf(face);
    return (at, clock.offsetAt(at));
  }

  String _zone() => place != null
      ? zoneLabel(placeOn(place!, _slot))
      : zoneLabel(switch (devicePlace(_slot)) {
          final here when here.offset == _moment().$2 => here,
          _ => Place(_moment().$2),
        });

  Future<void> _chooseZone() async {
    final chosen = await choosePlace(context, _slot);
    if (chosen == null || !mounted) return;
    setState(() {
      place = chosen;
      changed = true;
      error = null;
    });
  }

  bool changed = false, saving = false;
  String? error;

  Future<void> _run(
    Future<void> Function() action, {
    bool deleted = false,
  }) async {
    setState(() => saving = true);
    try {
      await action();
      if (!mounted) return;
      Navigator.pop(context);
      if (deleted) widget.onDeleted();
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = describeError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr.daymarkEditRecord),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MomentButtons(
          wall: wall,
          today: made.isAfter(clock.today()) ? made : clock.today(),
          onChanged: (next) => setState(() {
            wall = next;
            changed = true;
            error = null;
          }),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('record-zone'),
          icon: const Icon(Icons.public_rounded, size: 17),
          label: Text(_zone()),
          onPressed: saving ? null : _chooseZone,
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(error!, style: TextStyle(color: danger, fontSize: 13)),
          ),
      ],
    ),
    actionsAlignment: MainAxisAlignment.spaceBetween,
    actions: [
      TextButton(
        onPressed: saving
            ? null
            : () => _run(
                () => widget.controller.removeRecord(
                  widget.entry.id,
                  widget.record,
                ),
                deleted: true,
              ),
        child: Text(tr.commonDelete, style: TextStyle(color: danger)),
      ),
      Wrap(
        alignment: WrapAlignment.end,
        children: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            child: Text(tr.commonCancel),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: saving
                ? null
                : () => _run(() async {
                    if (!changed) return;
                    final (at, offset) = _moment();
                    await widget.controller.correctRecord(
                      widget.entry.id,
                      widget.record,
                      at,
                      offset: offset,
                    );
                  }),
            child: Text(tr.commonSave),
          ),
        ],
      ),
    ],
  );
}
