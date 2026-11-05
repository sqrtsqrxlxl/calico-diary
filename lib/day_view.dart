import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'model.dart';
import 'storage.dart';
import 'theme.dart';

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
    required this.onPaintRange,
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
  final Future<void> Function(DateTime day, List<int> slots, String? tagId)
  onPaintRange;

  @override
  State<DayView> createState() => _DayViewState();
}

class _DayViewState extends State<DayView> {
  bool calendarOpen = false;
  double swipeDistance = 0;
  final timelineScroll = ScrollController();
  final paletteScroll = ScrollController();
  final contentKey = GlobalKey();
  final viewportKey = GlobalKey();
  bool scrollMode = false;
  int? strokeStart, strokeEnd;
  int? strokeAnchor;
  String? strokeTag;
  DateTime? strokeDay;
  Offset? strokePosition;
  Timer? edgeScroll;
  bool savingStroke = false;
  int strokeToken = 0;

  bool get hasBrush =>
      widget.erasing ||
      widget.journal.state.tags[widget.brush]?.archived == false;
  bool get canPaint =>
      hasBrush && !widget.selecting && !scrollMode && !savingStroke;

  @override
  void didUpdateWidget(DayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.brush != oldWidget.brush ||
        widget.erasing != oldWidget.erasing) {
      scrollMode = false;
    }
    if (strokeStart != null &&
        (dayKey(widget.day) != dayKey(strokeDay!) ||
            !hasBrush ||
            widget.selecting ||
            widget.brush != oldWidget.brush ||
            widget.erasing != oldWidget.erasing)) {
      _clearStroke();
    }
  }

  int? _slotAt(Offset global) {
    final box = contentKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || box.size.height == 0) return null;
    final point = box.globalToLocal(global);
    // The hour labels form a separate, always-scrollable gutter.
    if (point.dx < 30 || point.dx > box.size.width) return null;
    final row = (point.dy / (box.size.height / 24)).floor().clamp(0, 23);
    final column = point.dx < 30 + (box.size.width - 30) / 2 ? 0 : 1;
    return row * 2 + column;
  }

  void _startStroke(int slot, DragStartDetails details) {
    if (!canPaint) return;
    setState(() {
      strokeToken++;
      strokeStart = slot;
      strokeEnd = _slotAt(details.globalPosition) ?? slot;
      strokeTag = widget.erasing ? null : widget.brush;
      strokeDay = widget.day;
      strokePosition = details.globalPosition;
    });
    edgeScroll = Timer.periodic(
      const Duration(milliseconds: 32),
      (_) => _scrollAtEdge(),
    );
  }

  void _updateStroke(Offset position) {
    if (strokeStart == null || savingStroke) return;
    strokePosition = position;
    final slot = _slotAt(position);
    if (slot != null && slot != strokeEnd) {
      setState(() {
        strokeEnd = slot;
      });
    }
  }

  void _scrollAtEdge() {
    if (strokeStart == null ||
        savingStroke ||
        strokePosition == null ||
        !timelineScroll.hasClients) {
      return;
    }
    final box = viewportKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final point = box.globalToLocal(strokePosition!);
    if (point.dx < 30 || point.dx > box.size.width) return;
    const edge = 40.0;
    final double speed;
    if (point.dy < edge) {
      speed = -12 * ((edge - point.dy) / edge).clamp(0.0, 1.0);
    } else if (point.dy > box.size.height - edge) {
      speed = 12 * ((point.dy - box.size.height + edge) / edge).clamp(0.0, 1.0);
    } else {
      return;
    }
    final next = (timelineScroll.offset + speed).clamp(
      0.0,
      timelineScroll.position.maxScrollExtent,
    );
    if (next != timelineScroll.offset) {
      timelineScroll.jumpTo(next);
      _updateStroke(strokePosition!);
    }
  }

  void _clearStroke() {
    edgeScroll?.cancel();
    edgeScroll = null;
    strokeStart = null;
    strokeEnd = null;
    strokeTag = null;
    strokeDay = null;
    strokePosition = null;
    savingStroke = false;
    strokeToken++;
  }

  void _cancelStroke() {
    if (strokeStart != null) setState(_clearStroke);
  }

  Future<void> _finishStroke() async {
    if (strokeStart == null || savingStroke) return;
    edgeScroll?.cancel();
    edgeScroll = null;
    final first = min(strokeStart!, strokeEnd!),
        last = max(strokeStart!, strokeEnd!);
    final token = strokeToken, date = strokeDay!, tag = strokeTag;
    setState(() {
      savingStroke = true;
    });
    try {
      await widget.onPaintRange(
        date,
        List.generate(last - first + 1, (index) => first + index),
        tag,
      );
    } finally {
      if (mounted && strokeToken == token) setState(_clearStroke);
    }
  }

  void _chooseBrush(String? tag) {
    setState(() {
      scrollMode = false;
    });
    widget.onBrush(tag);
  }

  Widget _dateSwipe(Widget child, {Key? key}) => GestureDetector(
    key: key,
    behavior: HitTestBehavior.opaque,
    onHorizontalDragStart: (_) {
      swipeDistance = 0;
    },
    onHorizontalDragUpdate: (details) {
      swipeDistance += details.delta.dx;
    },
    onHorizontalDragEnd: (details) {
      final velocity = details.primaryVelocity ?? 0;
      if (swipeDistance.abs() >= 60 || velocity.abs() >= 350) {
        final direction = swipeDistance.abs() >= 60 ? swipeDistance : velocity;
        _changeDay(shiftDay(widget.day, direction < 0 ? 1 : -1));
      }
    },
    child: child,
  );

  Widget _paintSurface(Widget child) => RawGestureDetector(
    gestures: {
      if (canPaint)
        _PaintDragRecognizer:
            GestureRecognizerFactoryWithHandlers<_PaintDragRecognizer>(
              _PaintDragRecognizer.new,
              (recognizer) {
                recognizer.isPaintPosition = (position) =>
                    _slotAt(position) != null;
                recognizer.onDown = (details) {
                  strokeAnchor = _slotAt(details.globalPosition);
                };
                recognizer.onStart = (details) {
                  if (strokeAnchor != null) {
                    _startStroke(strokeAnchor!, details);
                  }
                };
                recognizer.onUpdate = (details) =>
                    _updateStroke(details.globalPosition);
                recognizer.onEnd = (_) => _finishStroke();
                recognizer.onCancel = _cancelStroke;
              },
            ),
    },
    child: child,
  );

  @override
  void dispose() {
    edgeScroll?.cancel();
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
            _dateSwipe(_dateBar(), key: const ValueKey('day-date-swipe')),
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
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () =>
                                    _changeDay(calendarDay(DateTime.now())),
                                child: const Text('Today'),
                              ),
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
              child: _dateSwipe(
                Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, timelineBounds) {
                          final rowHeight = wide
                              ? (timelineBounds.maxHeight / 24).clamp(
                                  18.0,
                                  36.0,
                                )
                              : (timelineBounds.maxHeight / 24).clamp(
                                  40.0,
                                  48.0,
                                );
                          return Scrollbar(
                            controller: timelineScroll,
                            thumbVisibility: wide,
                            child: SizedBox(
                              key: viewportKey,
                              child: SingleChildScrollView(
                                key: const ValueKey('day-timeline'),
                                controller: timelineScroll,
                                child: _paintSurface(
                                  Column(
                                    key: contentKey,
                                    children: [
                                      for (var hour = 0; hour < 24; hour++)
                                        SizedBox(
                                          key: ValueKey('hour-row-$hour'),
                                          height: rowHeight,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 3,
                                            ),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: 22,
                                                  child: Text(
                                                    '$hour',
                                                    textAlign: TextAlign.right,
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: muted,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Expanded(
                                                  child: _block(hour * 2),
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: _block(hour * 2 + 1),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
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
                key: const ValueKey('day-swipe'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dateBar() => SizedBox(
    height: 48,
    child: Row(
      children: [
        IconButton(
          tooltip: 'Previous day',
          onPressed: () => _changeDay(shiftDay(widget.day, -1)),
          icon: const Icon(Icons.chevron_left, size: 21),
        ),
        Expanded(
          child: Tooltip(
            message:
                '${widget.day.day} ${months[widget.day.month - 1]} ${widget.day.year}',
            child: InkWell(
              key: const ValueKey('day-date-toggle'),
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() {
                calendarOpen = !calendarOpen;
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        '${weekdays[widget.day.weekday - 1]}, ${widget.day.day} ${months[widget.day.month - 1].substring(0, 3)} ${widget.day.year}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      calendarOpen ? Icons.expand_less : Icons.expand_more,
                      size: 17,
                      color: muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Next day',
          onPressed: () => _changeDay(shiftDay(widget.day, 1)),
          icon: const Icon(Icons.chevron_right, size: 21),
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
      height: 40,
      child: Row(
        children: [
          Expanded(
            child: widget.selecting
                ? Text(
                    '${widget.selection.length} selected',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                : Row(
                    children: [
                      Text(
                        hoursLabel(total),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Text(
                        ' / 24h',
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
          ),
          if (widget.selecting) ...[
            TextButton(
              onPressed: widget.selection.length < 2 ? null : widget.onRange,
              child: const Text('Range'),
            ),
            TextButton(onPressed: widget.onSelectAll, child: const Text('All')),
            IconButton(
              tooltip: 'Cancel selection',
              onPressed: widget.onToggleSelection,
              icon: const Icon(Icons.close, size: 18),
            ),
          ] else ...[
            if (hasBrush)
              IconButton(
                tooltip: scrollMode ? 'Paint blocks' : 'Scroll timeline',
                onPressed: () => setState(() {
                  _clearStroke();
                  scrollMode = !scrollMode;
                }),
                icon: Icon(
                  scrollMode ? Icons.brush_outlined : Icons.pan_tool_outlined,
                  size: 18,
                ),
                color: scrollMode ? accent : ink,
              ),
            TextButton.icon(
              onPressed: widget.onToggleSelection,
              icon: const Icon(Icons.checklist_rounded, size: 17),
              label: const Text('Select'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _block(int slot) {
    final preview =
        strokeStart != null &&
        dayKey(widget.day) == dayKey(strokeDay!) &&
        slot >= min(strokeStart!, strokeEnd!) &&
        slot <= max(strokeStart!, strokeEnd!);
    final tag = preview
        ? widget.journal.state.tags[strokeTag]
        : widget.journal.state.tagAt(widget.day, slot);
    final night = slot < 12 || slot >= 36;
    final base = tag == null ? Colors.white : Color(tag.color);
    final color = night
        ? Color.alphaBlend(
            ink.withValues(alpha: tag == null ? 0.07 : 0.14),
            base,
          )
        : base;
    final foreground = tag == null
        ? muted
        : color.computeLuminance() > 0.42
        ? ink
        : Colors.white;
    final selected = widget.selection.contains(slot);
    final now = DateTime.now();
    final current =
        dayKey(widget.day) == dayKey(now) &&
        slot == now.hour * 2 + now.minute ~/ 30;
    final label =
        '${slotTime(slot)} – ${slotTime(slot + 1)}, ${tag?.name ?? 'Untracked'}';
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      onTap: savingStroke ? null : () => widget.onTap(slot),
      onLongPress: savingStroke ? null : () => widget.onLongPress(slot),
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          key: ValueKey('slot-surface-$slot'),
          color: color,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            key: ValueKey('slot-$slot'),
            borderRadius: BorderRadius.circular(4),
            onTap: savingStroke ? null : () => widget.onTap(slot),
            onLongPress: savingStroke ? null : () => widget.onLongPress(slot),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: selected
                      ? ink
                      : current
                      ? accent
                      : tag == null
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
                        fontSize: 11,
                        color: foreground,
                        fontWeight: FontWeight.w500,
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
                onTap: () => _chooseBrush(tag.id),
              ),
            ),
          const SizedBox(height: 8),
          Tooltip(
            message: 'Eraser',
            child: _PaletteButton(
              label: 'Eraser',
              color: muted,
              icon: Icons.backspace_outlined,
              selected: widget.erasing,
              onTap: () => _chooseBrush(null),
            ),
          ),
          const SizedBox(height: 6),
          _PaletteButton(
            label: 'New tag',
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

class _PaintDragRecognizer extends PanGestureRecognizer {
  bool Function(Offset) isPaintPosition = (_) => false;
  int? _pointer;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      _pointer == null &&
      isPaintPosition(event.position) &&
      super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    _pointer = event.pointer;
    super.addAllowedPointer(event);
  }

  @override
  void rejectGesture(int pointer) {
    super.rejectGesture(pointer);
    if (_pointer == pointer) _pointer = null;
  }

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind kind,
    double? slop,
  ) {
    // Match the parent scroll/date recognizers' threshold so slow strokes win
    // as reliably as fast ones, while taps and long presses remain available.
    return globalDistanceMoved.abs() > computeHitSlop(kind, gestureSettings);
  }

  @override
  void handleEvent(PointerEvent event) {
    // Flutter reports a recognized pan's pointer cancellation as an end.
    // Discard the preview first so system interruptions cannot save a stroke.
    if (event is PointerCancelEvent) onCancel?.call();
    super.handleEvent(event);
    if (event is PointerUpEvent || event is PointerCancelEvent) _pointer = null;
  }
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
      color: color.withValues(alpha: selected ? 0.17 : 0.06),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: selected ? color : Colors.transparent),
          ),
          child: Row(
            children: [
              if (icon != null)
                Icon(icon, size: 15, color: color)
              else
                Container(
                  width: 8,
                  height: 8,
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
                    fontSize: 12,
                    height: 1.2,
                    color: ink,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
