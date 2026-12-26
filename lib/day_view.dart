import 'dart:math';

import 'package:flutter/material.dart';

import 'model.dart';
import 'storage.dart';
import 'theme.dart';

/// Opening today's timeline brings the current hour into view. Widget tests
/// switch this off so the first rows stay where they tap.
bool scrollTimelineToNow = true;

class DayView extends StatefulWidget {
  const DayView({
    super.key,
    required this.journal,
    required this.day,
    required this.brush,
    required this.erasing,
    required this.selecting,
    required this.selection,
    required this.onDayChanged,
    required this.onTap,
    required this.onLongPress,
    required this.onBrush,
    required this.onNewTag,
    required this.onToggleSelection,
    required this.onRange,
    required this.onSelectAll,
  });

  final Journal journal;
  final DateTime day;
  final String? brush;
  final bool erasing;
  final bool selecting;
  final Set<int> selection;
  final ValueChanged<DateTime> onDayChanged;
  final ValueChanged<int> onTap;
  final ValueChanged<int> onLongPress;
  final ValueChanged<String?> onBrush;
  final VoidCallback onNewTag;
  final VoidCallback onToggleSelection;
  final VoidCallback onRange;
  final VoidCallback onSelectAll;

  @override
  State<DayView> createState() => _DayViewState();
}

class _DayViewState extends State<DayView> {
  bool calendarOpen = false;
  final timelineScroll = ScrollController();
  final paletteScroll = ScrollController();
  double rowHeight = 44;

  bool get _today => dayKey(widget.day) == dayKey(DateTime.now());

  @override
  void initState() {
    super.initState();
    _showNow();
  }

  @override
  void didUpdateWidget(DayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Other days keep the scroll position, so the same hours line up while
    // stepping between them.
    if (dayKey(oldWidget.day) != dayKey(widget.day) && _today) _showNow();
  }

  /// Puts the current hour a couple of rows below the top of the timeline,
  /// so a phone does not open on midnight every time.
  void _showNow() {
    if (!scrollTimelineToNow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !timelineScroll.hasClients) return;
      final position = timelineScroll.position;
      if (!_today) return;
      position.jumpTo(
        ((DateTime.now().hour - 2) * rowHeight).clamp(
          0.0,
          position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  void dispose() {
    timelineScroll.dispose();
    paletteScroll.dispose();
    super.dispose();
  }

  void _changeDay(DateTime date) {
    setState(() {
      calendarOpen = false;
    });
    widget.onDayChanged(date);
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 740;
    return Padding(
      padding: EdgeInsets.fromLTRB(wide ? 36 : 16, 8, wide ? 36 : 16, 12),
      child: LayoutBuilder(
        builder: (context, bounds) => Column(
          children: [
            _dateBar(),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: calendarOpen
                  ? SizedBox(
                      key: const ValueKey('day-calendar'),
                      height: min(360, max(0, bounds.maxHeight - 150)),
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            CalendarDatePicker(
                              key: ValueKey(dayKey(widget.day)),
                              initialDate: widget.day,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100, 12, 31),
                              onDateChanged: _changeDay,
                            ),
                          ],
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            _tools(),
            const SizedBox(height: 6),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, timelineBounds) {
                        // A phone on its side is wide too, but too low for the
                        // whole day at a size that can be read and tapped.
                        rowHeight =
                            wide && MediaQuery.sizeOf(context).height >= 600
                            ? (timelineBounds.maxHeight / 24).clamp(18.0, 36.0)
                            : (timelineBounds.maxHeight / 24).clamp(40.0, 48.0);
                        return Scrollbar(
                          controller: timelineScroll,
                          thumbVisibility: wide,
                          child: SingleChildScrollView(
                            key: const ValueKey('day-timeline'),
                            controller: timelineScroll,
                            child: Column(
                              children: [
                                for (var hour = 0; hour < 24; hour++)
                                  SizedBox(
                                    key: ValueKey('hour-row-$hour'),
                                    height: rowHeight,
                                    child: Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 22,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerRight,
                                              child: Text(
                                                '$hour',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: muted,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(child: _block(hour * 2)),
                                          const SizedBox(width: 4),
                                          Expanded(child: _block(hour * 2 + 1)),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: wide
                        ? 192
                        : (bounds.maxWidth * 0.37).clamp(112.0, 150.0),
                    child: _palette(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateBar() => SizedBox(
    key: const ValueKey('day-date-bar'),
    height: 48,
    child: Row(
      children: [
        PebbleButton(
          tooltip: tr.kronoPreviousDay,
          onPressed: () => _changeDay(shiftDay(widget.day, -1)),
          icon: Icons.chevron_left_rounded,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Tooltip(
            message: plainDate(widget.day),
            child: InkWell(
              key: const ValueKey('day-date-toggle'),
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() {
                calendarOpen = !calendarOpen;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          mediumDate(widget.day),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      calendarOpen
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                      size: 20,
                      color: accent,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        PebbleButton(
          tooltip: tr.kronoNextDay,
          onPressed: () => _changeDay(shiftDay(widget.day, 1)),
          icon: Icons.chevron_right_rounded,
        ),
      ],
    ),
  );

  Widget _tools() {
    final total = widget.journal.state
        .totals(widget.day, 1)
        .values
        .fold<int>(0, (sum, count) => sum + count);
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          Expanded(
            child: widget.selecting
                ? Text(
                    widget.selection.isEmpty
                        ? tr.kronoTapBlocksToSelect
                        : tr.kronoBlockSelection(n: widget.selection.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: burgundy,
                    ),
                  )
                : Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: ShapeDecoration(
                        color: roseWash,
                        shape: StadiumBorder(),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              hoursLabel(total),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: burgundy,
                              ),
                            ),
                            Text(
                              ' / ${tr.sharedH(hours: '24')}',
                              style: TextStyle(fontSize: 13, color: muted),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          if (widget.selecting) ...[
            Tooltip(
              message: tr.kronoAlsoSelectEveryBlockBetweenThe,
              child: TextButton(
                onPressed: widget.selection.length < 2 ? null : widget.onRange,
                child: Text(tr.kronoRange),
              ),
            ),
            Tooltip(
              message: tr.kronoSelectTheWholeDay,
              child: TextButton(
                onPressed: widget.onSelectAll,
                child: Text(tr.kronoAll),
              ),
            ),
            IconButton(
              tooltip: tr.kronoCancelSelection,
              onPressed: widget.onToggleSelection,
              icon: const Icon(Icons.close, size: 18),
            ),
          ] else ...[
            // Away from the arrows, which stay in one place on every day, so
            // repeated taps never land on this.
            if (!_today) ...[
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: palette.onAccent,
                  backgroundColor: accent,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  minimumSize: const Size(0, 38),
                ),
                onPressed: () => _changeDay(calendarDay(DateTime.now())),
                child: Text(tr.commonToday),
              ),
              const SizedBox(width: 8),
            ],
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: widget.onToggleSelection,
              icon: const Icon(Icons.checklist_rounded, size: 17),
              label: Text(tr.commonSelect),
            ),
          ],
        ],
      ),
    );
  }

  Widget _block(int slot) {
    final tag = widget.journal.state.tagAt(widget.day, slot);
    final night = slot < 12 || slot >= 36;
    final base = tag == null ? card : Color(tag.color);
    final color = night
        ? Color.alphaBlend(
            burgundy.withValues(alpha: tag == null ? 0.05 : 0.12),
            tag == null ? sand : base,
          )
        : base;
    final foreground = tag == null
        ? muted
        : color.computeLuminance() > 0.42
        ? inkOnLight
        : Colors.white;
    final selected = widget.selection.contains(slot);
    final now = DateTime.now();
    final current =
        dayKey(widget.day) == dayKey(now) &&
        slot == now.hour * 2 + now.minute ~/ 30;
    final label = tr.slotDescription(
      start: slotTime(slot),
      end: slotTime(slot + 1),
      tag: tag?.name ?? tr.untracked,
    );
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: () => widget.onTap(slot),
      onLongPress: () => widget.onLongPress(slot),
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          key: ValueKey('slot-surface-$slot'),
          color: color,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            key: ValueKey('slot-$slot'),
            borderRadius: BorderRadius.circular(9),
            onTap: () => widget.onTap(slot),
            onLongPress: () => widget.onLongPress(slot),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: selected
                      ? burgundy
                      : current
                      ? accent
                      : tag == null && !night
                      ? line
                      : Colors.transparent,
                  width: selected || current ? 2 : 1,
                ),
              ),
              child: selected
                  ? Icon(Icons.check, size: 13, color: foreground)
                  : tag == null
                  ? null
                  : Text(
                      tag.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        // Fits the lowest rows without being cut off.
                        height: 1.1,
                        color: foreground,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _palette() => Scrollbar(
    controller: paletteScroll,
    child: SingleChildScrollView(
      key: const ValueKey('day-palette'),
      controller: paletteScroll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final tag in widget.journal.state.activeTags)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _PaletteButton(
                label: tag.name,
                color: Color(tag.color),
                selected: !widget.erasing && widget.brush == tag.id,
                onTap: () => widget.onBrush(tag.id),
              ),
            ),
          const SizedBox(height: 8),
          Tooltip(
            message: tr.kronoEraser,
            child: _PaletteButton(
              label: tr.kronoEraser,
              color: muted,
              icon: Icons.backspace_outlined,
              selected: widget.erasing,
              onTap: () => widget.onBrush(null),
            ),
          ),
          const SizedBox(height: 6),
          _PaletteButton(
            label: tr.commonNewTag,
            color: muted,
            icon: Icons.add,
            selected: false,
            onTap: widget.onNewTag,
          ),
        ],
      ),
    ),
  );
}

class _PaletteButton extends StatelessWidget {
  const _PaletteButton({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? color.withValues(alpha: 0.2) : card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? color : line,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Row(
            children: [
              if (icon != null)
                Icon(icon, size: 15, color: color)
              else
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.2,
                    color: ink,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              if (selected)
                Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(Icons.brush, size: 15, color: burgundy),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
