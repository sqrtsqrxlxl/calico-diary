import 'dart:math';

import 'package:flutter/material.dart';

import 'cities.dart';
import 'journey.dart';
import 'model.dart';
import 'storage.dart';
import 'theme.dart';
import 'transit_sheet.dart';

/// Opening today's timeline brings the current hour into view. Widget tests
/// switch this off so the first rows stay where they tap.
bool scrollTimelineToNow = true;

class DayView extends StatefulWidget {
  const DayView({
    super.key,
    required this.journal,
    required this.page,
    required this.today,
    required this.transit,
    required this.brush,
    required this.erasing,
    required this.selecting,
    required this.selection,
    required this.onDayChanged,
    required this.onPage,
    required this.onTap,
    required this.onJourney,
    required this.onTransit,
    required this.onLongPress,
    required this.onBrush,
    required this.onNewTag,
    required this.onToggleSelection,
    required this.onRange,
    required this.onSelectAll,
  });

  final Journal journal;
  final DayPage page;

  /// Whether [page] is the one that now is on.
  final bool today;

  /// Whether the next tap is the time a journey leaves.
  final bool transit;
  final String? brush;
  final bool erasing;
  final bool selecting;
  final Set<Cell> selection;
  final ValueChanged<DateTime> onDayChanged;
  final ValueChanged<DayPage> onPage;

  /// A tap on a block: where its tag is kept, how many journeys came before
  /// it, and its time on the wall, or null on board.
  final void Function(Cell cell, int leg, int? wall) onTap;
  final ValueChanged<Journey> onJourney;
  final VoidCallback onTransit;
  final ValueChanged<Cell> onLongPress;
  final ValueChanged<String?> onBrush;
  final VoidCallback onNewTag;
  final VoidCallback onToggleSelection;

  /// Given every block on the page, in order.
  final ValueChanged<List<Cell>> onRange;
  final ValueChanged<List<Cell>> onSelectAll;

  @override
  State<DayView> createState() => _DayViewState();
}

class _DayViewState extends State<DayView> {
  bool calendarOpen = false;
  final timelineScroll = ScrollController();
  final paletteScroll = ScrollController();
  double rowHeight = 44;

  /// Journeys whose time on board is open.
  final Set<String> opened = {};

  /// How far down the row for the current hour is.
  double? nowOffset;

  Itinerary get plan => widget.journal.state.itinerary;
  DayPage get page => widget.page;
  bool get _today => widget.today;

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
    final before = oldWidget.page;
    if ((dayKey(before.day) != dayKey(page.day) || before.leg != page.leg) &&
        _today) {
      _showNow();
    }
  }

  /// Puts the current hour a couple of rows below the top of the timeline,
  /// so a phone does not open on midnight every time.
  void _showNow() {
    if (!scrollTimelineToNow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !timelineScroll.hasClients) return;
      final position = timelineScroll.position;
      if (!_today || nowOffset == null) return;
      position.jumpTo(
        (nowOffset! - 2 * rowHeight).clamp(0.0, position.maxScrollExtent),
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

  void _changePage(DayPage next) {
    setState(() => calendarOpen = false);
    widget.onPage(next);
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
                              key: ValueKey(dayKey(page.day)),
                              initialDate: page.day,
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
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: _rows(timelineBounds.maxWidth),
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
          onPressed: () => _changePage(plan.previous(page)),
          icon: Icons.chevron_left_rounded,
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Tooltip(
            message: plainDate(page.day),
            child: InkWell(
              key: const ValueKey('day-date-toggle'),
              borderRadius: BorderRadius.circular(24),
              onTap: () => setState(() {
                calendarOpen = !calendarOpen;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          children: [
                            Text(
                              _title(),
                              style: const TextStyle(
                                fontSize: 18,
                                height: 1.3,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                              ),
                            ),
                            Text(
                              _clock(),
                              key: const ValueKey('day-zone'),
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.3,
                                fontWeight: FontWeight.w700,
                                color: travelInk,
                              ),
                            ),
                          ],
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
          onPressed: () => _changePage(plan.next(page)),
          icon: Icons.chevron_right_rounded,
        ),
      ],
    ),
  );

  Widget _tools() {
    final total = _tracked();
    return SizedBox(
      height: 46,
      child: Row(
        children: [
          Expanded(
            child: widget.transit
                ? Text(
                    tr.travelTapWhenYouLeave,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: burgundy,
                    ),
                  )
                : widget.selecting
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
                              ' / ${hoursLabel(page.length)}',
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
                onPressed: widget.selection.length < 2
                    ? null
                    : () => widget.onRange(_cells()),
                child: Text(tr.kronoRange),
              ),
            ),
            Tooltip(
              message: tr.kronoSelectTheWholeDay,
              child: TextButton(
                onPressed: () => widget.onSelectAll(_cells()),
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

  /// "Sat 26 Dec 2026", or both dates when a journey ends on another.
  String _title() => dayKey(page.day) == dayKey(page.lastDay)
      ? mediumDate(page.day)
      : page.lastDay.isBefore(page.day)
      ? mediumDate(page.day)
      : dateSpan(page.day, page.lastDay);

  /// The place whose clock the page is on, or both ends of the way.
  String _clock() {
    final start = wallSlot(page.day, 0);
    final from = plan.placeAt(page.leg);
    if (page.journeys.isNotEmpty && page.journeys.last.ready) {
      final a = page.journeys.first.from, b = page.journeys.last.end;
      if (placeLabel(a) != placeLabel(b)) {
        return tr.travelRoute(from: placeLabel(a), to: placeLabel(b));
      }
    }
    return zoneLabel(from == null ? devicePlace(start) : placeOn(from, start));
  }

  int _tracked() {
    var total = page.journeys.fold(0, (sum, j) => sum + j.blocks);
    for (final part in page.stretches) {
      for (var wall = part.from; wall < part.to; wall++) {
        if (widget.journal.state.tagIn(plan.cellAt(part.leg, wall)) != null) {
          total++;
        }
      }
    }
    return total;
  }

  /// Every block that can be painted, from the top down.
  List<Cell> _cells() => page.waiting != null
      ? const []
      : [
          for (final (i, part) in page.stretches.indexed) ...[
            for (var wall = part.from; wall < part.to; wall++)
              plan.cellAt(part.leg, wall),
            if (page.journeys.elementAtOrNull(i) case final journey?
                when opened.contains(journey.id))
              for (var n = 0; n < journey.blocks; n++)
                JourneyCell(journey.id, n, aboard: true),
          ],
        ];

  /// The block the clock is in now, and how many journeys came before it.
  (int, int) _now() {
    final now = DateTime.now();
    final minutes =
        now.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;
    return (
      plan.journeys.where((j) => j.ready && j.instant <= minutes).length,
      wallSlot(now, now.hour * 2 + now.minute ~/ 30),
    );
  }

  List<Widget> _rows(double width) {
    final rows = <Widget>[];
    final scale = max(1.0, MediaQuery.textScalerOf(context).scale(13) / 13);
    final (nowLeg, nowWall) = _now();
    var top = 0.0;
    nowOffset = null;
    void add(double height, Widget child, {Key? key}) {
      rows.add(SizedBox(key: key, height: height, child: child));
      top += height;
    }

    if (page.waiting case final journey?) {
      final link = _Link.waiting(journey, width: width, scale: scale);
      add(link.height, _link(link, journey, withDate: true));
    }
    for (final (i, part) in page.stretches.indexed) {
      final before = i == 0 ? null : page.journeys[i - 1];
      final after = page.journeys.elementAtOrNull(i);
      // Half an hour is too short for a block of its own at each end.
      final landing = before == null || before.blocks == 1
          ? null
          : part.from - 1;
      final first = ((landing ?? part.from) / 2).floor();
      final stop = after == null
          ? (part.to / 2).ceil()
          : (after.start / 2).floor() + 1;
      for (var hour = first; hour < stop; hour++) {
        if (hour > first && hour % 24 == 0) {
          add(
            36 * scale,
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 30),
                child: Text(
                  shortDateWithWeekday(wallDay(hour * 2)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        }
        Widget at(int wall) {
          if (wall == landing) return _end(before!, leaving: false);
          if (wall < part.from) return const SizedBox();
          if (after != null && wall >= after.start) {
            return wall == after.start
                ? _end(after, leaving: true)
                : const SizedBox();
          }
          return _block(
            wall,
            part.leg,
            now: part.leg == nowLeg && wall == nowWall,
          );
        }

        if (part.leg == nowLeg && hour == (nowWall / 2).floor()) {
          nowOffset = top;
        }
        final own = part.leg == page.leg && _onDay(hour * 2);
        add(
          rowHeight,
          key: ValueKey(
            own ? 'hour-row-${hour % 24}' : 'hour-row-${part.leg}-$hour',
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      '${hour % 24}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: muted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: at(hour * 2)),
                const SizedBox(width: 4),
                Expanded(child: at(hour * 2 + 1)),
              ],
            ),
          ),
        );
      }
      if (after != null) {
        final link = after.ready
            ? _Link(
                after,
                width: width,
                scale: scale,
                rows: opened.contains(after.id) ? (after.blocks / 2).ceil() : 0,
              )
            : _Link.waiting(after, width: width, scale: scale);
        add(
          link.height,
          _link(
            link,
            after,
            // The date is told apart where it is not the one just above.
            withDate:
                after.ready &&
                (after.landingDay != dayNumber(after.start) ||
                    (after.shift != 0 && after.arrival <= after.start)),
          ),
        );
      }
    }
    // Room to bring the block a journey leaves in above the panel.
    if (page.journeys.isNotEmpty && !page.journeys.last.ready) {
      rows.add(const SizedBox(height: 420));
    }
    return rows;
  }

  bool _onDay(int wall) => dayNumber(wall) == dayNumber(wallSlot(page.day, 0));

  /// The line from one block to the other, with the time it takes on it.
  Widget _link(_Link link, Journey journey, {required bool withDate}) {
    Widget label(Place place, int wall, bool right, {required bool dated}) {
      final x = link.x(right);
      return Positioned(
        left: right ? 0 : x + 12,
        right: right ? link.width - x + 12 : 0,
        top: wall == journey.start && place == journey.from ? 3 : null,
        bottom: wall == journey.start && place == journey.from ? null : 3,
        height: link.labelHeight,
        child: Align(
          alignment: right ? Alignment.centerRight : Alignment.centerLeft,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onJourney(journey),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                crossAxisAlignment: right
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  Text(
                    placeLabel(place),
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: travelInk,
                    ),
                  ),
                  Text(
                    dated ? momentLabel(wall) : slotTime(wall % 48),
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final open = link.rows > 0;
    final locked = page.waiting != null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: CustomPaint(painter: _LinkPainter(link))),
        label(journey.from, journey.start, link.fromRight, dated: locked),
        Positioned(
          left: link.pillLeft,
          top: link.pillTop,
          width: link.pillWidth,
          height: link.pillHeight,
          child: journey.ready
              ? Material(
                  color: card,
                  shape: StadiumBorder(
                    side: BorderSide(color: accent, width: 2),
                  ),
                  child: Semantics(
                    button: true,
                    expanded: open,
                    label:
                        '${travelName(journey.mode)}, ${hoursLabel(journey.blocks)}',
                    excludeSemantics: true,
                    onTap: () => _toggle(journey),
                    child: InkWell(
                      key: ValueKey('journey-${journey.id}'),
                      customBorder: const StadiumBorder(),
                      onTap: () => _toggle(journey),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              Text(
                                hoursLabel(journey.blocks),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: travelInk,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                open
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
                )
              : FilledButton(
                  key: const ValueKey('journey-set-up'),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: Size.zero,
                  ),
                  onPressed: () => widget.onJourney(journey),
                  child: FittedBox(child: Text(tr.travelSetUp)),
                ),
        ),
        if (open)
          Positioned(
            left: 0,
            right: 0,
            top: link.boardTop,
            height: link.boardHeight,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 2),
              decoration: BoxDecoration(
                color: Color.alphaBlend(accent.withValues(alpha: .16), card),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  for (var n = 0; n < journey.blocks; n += 2)
                    SizedBox(
                      height: _Link.rowHeight,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 28,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  tr.sharedH(hours: '${n ~/ 2}'),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: travelInk,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(child: _aboard(journey, n)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: n + 1 < journey.blocks
                                  ? _aboard(journey, n + 1)
                                  : const SizedBox(),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        if (journey.ready)
          label(journey.end, journey.arrival, link.toRight, dated: withDate),
      ],
    );
  }

  void _toggle(Journey journey) => setState(
    () => opened.contains(journey.id)
        ? opened.remove(journey.id)
        : opened.add(journey.id),
  );

  /// The block a journey leaves or arrives in.
  Widget _end(Journey journey, {required bool leaving}) {
    final label = tr.slotDescription(
      start: slotTime((leaving ? journey.start : journey.arrival - 1) % 48),
      end: slotTime((leaving ? journey.start : journey.arrival - 1) % 48 + 1),
      tag:
          '${travelName(journey.mode)}, '
          '${placeLabel(leaving ? journey.from : journey.end)}',
    );
    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      onTap: () => widget.onJourney(journey),
      child: Tooltip(
        message: label,
        child: Material(
          color: accent,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            key: ValueKey('${leaving ? 'leave' : 'arrive'}-${journey.id}'),
            borderRadius: BorderRadius.circular(9),
            onTap: () => widget.onJourney(journey),
            child: Center(
              child: FittedBox(
                child: Icon(
                  endIcon(journey.mode, leaving: leaving),
                  size: 21,
                  color: palette.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _block(int wall, int leg, {required bool now}) {
    final slot = wall % 48;
    final cell = plan.cellAt(leg, wall);
    final tag = widget.journal.state.tags[widget.journal.state.tagIn(cell)];
    final night = slot < 12 || slot >= 36;
    final base = tag == null ? card : Color(tag.color);
    final locked = page.waiting != null;
    final block = _surface(
      cell,
      name: leg == page.leg && _onDay(wall) ? '$slot' : '$leg-$wall',
      tag: tag,
      color: night
          ? Color.alphaBlend(
              burgundy.withValues(alpha: tag == null ? 0.05 : 0.12),
              tag == null ? sand : base,
            )
          : base,
      outline: now
          ? accent
          : tag == null && !night
          ? line
          : Colors.transparent,
      thick: now,
      label: tr.slotDescription(
        start: slotTime(slot),
        end: slotTime(slot + 1),
        tag: tag?.name ?? tr.untracked,
      ),
      onTap: locked ? null : () => widget.onTap(cell, leg, wall),
    );
    return locked ? Opacity(opacity: .45, child: block) : block;
  }

  /// Half an hour on board, counted from when it left.
  Widget _aboard(Journey journey, int n) {
    final cell = JourneyCell(journey.id, n, aboard: true);
    final tag = widget.journal.state.tags[journey.aboard[n]];
    return _surface(
      cell,
      name: 'aboard-$n',
      tag: tag,
      color: tag == null
          ? Color.alphaBlend(accent.withValues(alpha: .34), card)
          : Color(tag.color),
      outline: Colors.transparent,
      thick: false,
      label: tr.travelAfterLeaving(
        time: hoursLabel(n),
        tag: tag?.name ?? tr.travelTransit,
      ),
      onTap: () => widget.onTap(cell, 0, null),
    );
  }

  Widget _surface(
    Cell cell, {
    required String name,
    required ActivityTag? tag,
    required Color color,
    required Color outline,
    required bool thick,
    required String label,
    required VoidCallback? onTap,
  }) {
    final foreground = tag == null
        ? muted
        : color.computeLuminance() > 0.42
        ? inkOnLight
        : Colors.white;
    final selected = widget.selection.contains(cell);
    final onLongPress = onTap == null ? null : () => widget.onLongPress(cell);
    return Semantics(
      label: label,
      button: true,
      enabled: onTap != null,
      selected: selected,
      onTap: onTap,
      onLongPress: onLongPress,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          key: ValueKey('slot-surface-$name'),
          color: color,
          borderRadius: BorderRadius.circular(9),
          child: InkWell(
            key: ValueKey('slot-$name'),
            borderRadius: BorderRadius.circular(9),
            onTap: onTap,
            onLongPress: onLongPress,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: selected ? burgundy : outline,
                  width: selected || thick ? 2 : 1,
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
                selected:
                    !widget.transit &&
                    !widget.erasing &&
                    widget.brush == tag.id,
                onTap: () => widget.onBrush(tag.id),
              ),
            ),
          const SizedBox(height: 8),
          _PaletteButton(
            key: const ValueKey('transit-brush'),
            label: tr.travelTransit,
            color: accent,
            icon: Icons.route_rounded,
            selected: widget.transit,
            onTap: widget.onTransit,
          ),
          const SizedBox(height: 6),
          Tooltip(
            message: tr.kronoEraser,
            child: _PaletteButton(
              label: tr.kronoEraser,
              color: muted,
              icon: Icons.backspace_outlined,
              selected: widget.erasing && !widget.transit,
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
    super.key,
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

  Widget _text(int lines) => Text(
    label,
    maxLines: lines,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontSize: 13,
      height: 1.2,
      color: ink,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
    ),
  );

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
                child: icon != null && !label.contains(' ')
                    // One of the app's own words shrinks rather than breaks.
                    ? FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: _text(1),
                      )
                    : _text(2),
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

/// Where everything between the block a journey leaves in and the one it
/// arrives in goes. The line drops from the one, and turns once if the other
/// is in the other column.
class _Link {
  _Link(
    Journey journey, {
    required this.width,
    required this.scale,
    this.rows = 0,
  }) : ready = true,
       fromRight = journey.start.isOdd,
       toRight =
           (journey.blocks == 1 ? journey.arrival : journey.arrival - 1).isOdd;
  _Link.waiting(Journey journey, {required this.width, required this.scale})
    : ready = false,
      rows = 0,
      fromRight = journey.start.isOdd,
      toRight = journey.start.isOdd;

  static const rowHeight = 44.0;
  final double width, scale;
  final bool ready, fromRight, toRight;

  /// Rows of time on board, or none while it is closed.
  final int rows;

  double x(bool right) {
    final column = (width - 34) / 2;
    return right ? 34 + column * 1.5 : 30 + column / 2;
  }

  double get labelHeight => 38 * scale;
  double get pillWidth => min(88 * scale, width);
  double get pillHeight => 44 * scale;
  double get pillLeft =>
      (x(fromRight) - pillWidth / 2).clamp(0, width - pillWidth);
  double get pillTop => labelHeight + 10;
  double get _pillEnd => pillTop + pillHeight;
  double get boardTop => _pillEnd + 12;
  double get boardHeight => rows * rowHeight + 8;

  /// Where the line comes out again, and where it turns.
  double get low => rows == 0 ? _pillEnd : boardTop + boardHeight;
  double get turn => low + 14;
  double get height => !ready
      ? _pillEnd + 18
      : (fromRight == toRight ? low + 4 : turn + 2) + labelHeight + 4;
}

class _LinkPainter extends CustomPainter {
  _LinkPainter(this.link) : color = accent;
  final _Link link;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final a = link.x(link.fromRight), b = link.x(link.toRight);
    // Rows end with a gap, which the line crosses to reach the block.
    const above = -4.0;
    if (!link.ready) {
      for (var y = above; y < link.pillTop; y += 10) {
        canvas.drawLine(
          Offset(a, y),
          Offset(a, min(y + 5, link.pillTop)),
          paint,
        );
      }
      return;
    }
    final path = Path()
      ..moveTo(a, above)
      ..lineTo(a, link.pillTop + 2);
    if (link.rows > 0) {
      path
        ..moveTo(a, link.pillTop + link.pillHeight)
        ..lineTo(a, link.boardTop);
    }
    path.moveTo(a, link.low);
    if (a == b) {
      path.lineTo(a, size.height);
    } else {
      final turn = link.turn, r = b > a ? 10.0 : -10.0;
      path
        ..lineTo(a, turn - 10)
        ..quadraticBezierTo(a, turn, a + r, turn)
        ..lineTo(b - r, turn)
        ..quadraticBezierTo(b, turn, b, turn + 10)
        ..lineTo(b, size.height);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LinkPainter old) => true;
}
