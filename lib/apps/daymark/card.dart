import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../card_style.dart';
import '../../model.dart' show cardColor;
import '../../theme.dart';
import 'controller.dart';
import 'model.dart';

/// A card filled with a daymark's picture or colour. A picture that is missing
/// or unreadable leaves the colour, and no colour leaves a plain card.
class DaymarkSurface extends StatelessWidget {
  const DaymarkSurface({
    super.key,
    required this.entry,
    required this.controller,
    required this.builder,
    this.onTap,
    this.radius = 22,
    this.highlight = false,
  });
  final Daymark entry;
  final DaymarkController controller;
  final Widget Function(BuildContext context, CardInk ink) builder;
  final VoidCallback? onTap;
  final double radius;
  final bool highlight;

  Widget _surface(BuildContext context, ImageProvider? picture) {
    final color = cardColor(entry.color);
    final fill = color == null ? null : Color(color);
    final colours = picture != null
        ? CardInk.photo
        : fill != null
        ? CardInk.on(fill)
        : CardInk.plain;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: cardShadow,
      ),
      child: Material(
        color: fill ?? (highlight ? roseWash : card),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: highlight
              ? BorderSide(color: accent, width: 2)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: picture == null
              ? null
              : BoxDecoration(
                  image: DecorationImage(
                    image: picture,
                    fit: BoxFit.cover,
                    // Dark enough for white text on any picture, even snow.
                    colorFilter: const ColorFilter.mode(
                      Color(0x94000000),
                      BlendMode.srcOver,
                    ),
                  ),
                ),
          child: InkWell(onTap: onTap, child: builder(context, colours)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => entry.image == null
      ? _surface(context, null)
      : _Picture(
          key: ValueKey(entry.image),
          image: entry.image!,
          controller: controller,
          builder: _surface,
        );
}

/// Loads a picture and decodes it before showing it, so that a broken file is
/// the same as a missing one.
class _Picture extends StatefulWidget {
  const _Picture({
    super.key,
    required this.image,
    required this.controller,
    required this.builder,
  });
  final String image;
  final DaymarkController controller;
  final Widget Function(BuildContext context, ImageProvider? picture) builder;
  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  ImageProvider? picture;
  Uint8List? _seen;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_load);
    super.dispose();
  }

  /// Tries again after each refresh until the picture is there.
  Future<void> _load() async {
    if (picture != null) return;
    final bytes = await widget.controller.image(widget.image);
    if (bytes == null || identical(bytes, _seen) || !mounted) return;
    _seen = bytes;
    final next = ResizeImage(
      MemoryImage(bytes),
      width: 1400,
      policy: ResizeImagePolicy.fit,
    );
    var broken = false;
    await precacheImage(next, context, onError: (_, _) => broken = true);
    if (mounted && !broken) setState(() => picture = next);
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, picture);
}

/// Rebuilds every second while counts are shown in something shorter than a
/// day.
class Ticking extends StatefulWidget {
  const Ticking({super.key, required this.controller, required this.builder});
  final DaymarkController controller;
  final WidgetBuilder builder;
  @override
  State<Ticking> createState() => _TickingState();
}

class _TickingState extends State<Ticking> {
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = widget.controller.document.unit.index < CountUnit.days.index;
    if (live) {
      _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else {
      _timer?.cancel();
      _timer = null;
    }
    return widget.builder(context);
  }
}

/// How far along a daymark is, as a bar or as blocks that fill up.
class CountBar extends StatelessWidget {
  const CountBar({
    super.key,
    required this.entry,
    required this.controller,
    required this.colours,
    this.height = 10,
  });
  final Daymark entry;
  final DaymarkController controller;
  final CardInk colours;
  final double height;
  @override
  Widget build(BuildContext context) {
    final clock = controller.clock;
    final progress = entry.progress(clock);
    final track = colours.wash, fill = colours.count;
    return Semantics(
      label: '${(progress * 100).floor()}%',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: entry.style == CountStyle.bar
            ? ClipRRect(
                borderRadius: BorderRadius.circular(height / 2),
                child: ColoredBox(
                  color: track,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      heightFactor: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: fill,
                          borderRadius: BorderRadius.circular(height / 2),
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : _blocks(entry.blocks(clock), track, fill),
      ),
    );
  }

  Widget _blocks(({int filled, int total}) blocks, Color track, Color fill) =>
      Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < blocks.total; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: i < blocks.filled ? fill : track,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ],
      );
}

/// The count as a big number over its words.
class CountText extends StatelessWidget {
  const CountText({
    super.key,
    required this.count,
    required this.colours,
    this.size = 28,
    this.align = CrossAxisAlignment.end,
  });
  final DayCount count;
  final CardInk colours;
  final double size;
  final CrossAxisAlignment align;
  @override
  Widget build(BuildContext context) => Semantics(
    label: count.text,
    excludeSemantics: true,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            count.big,
            maxLines: 1,
            style: TextStyle(
              fontFeatures: const [FontFeature.tabularFigures()],
              fontSize: RegExp(r'^\d').hasMatch(count.big) ? size : size * .75,
              height: 1.1,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: colours.count,
            ),
          ),
        ),
        if (count.small.isNotEmpty)
          Text(
            count.small,
            textAlign: align == CrossAxisAlignment.end
                ? TextAlign.end
                : TextAlign.start,
            style: TextStyle(
              fontSize: size * .25 + 6,
              height: 1.2,
              fontWeight: FontWeight.w700,
              color: colours.quiet,
            ),
          ),
      ],
    ),
  );
}

/// One daymark in the list: what it is, when, and how far away.
class DaymarkCard extends StatelessWidget {
  const DaymarkCard({
    super.key,
    required this.entry,
    required this.controller,
    this.onTap,
    this.onReset,
    this.trailing,
  });
  final Daymark entry;
  final DaymarkController controller;
  final VoidCallback? onTap, onReset;

  /// Shown last on the row, such as a Restore button.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) =>
      Ticking(controller: controller, builder: _build);

  Widget _build(BuildContext context) {
    final clock = controller.clock;
    final today = clock.today();
    final milestone = entry.milestoneToday(today);
    final when = entry.day(clock);
    final count = entry.count(clock, controller.document.unit);
    final never = when == null;
    return DaymarkSurface(
      entry: entry,
      controller: controller,
      onTap: onTap,
      highlight: milestone != null,
      builder: (context, colours) {
        final name = Row(
          children: [
            if (entry.emoji.isNotEmpty) ...[
              ExcludeSemantics(
                child: Text(entry.emoji, style: const TextStyle(fontSize: 27)),
              ),
              const SizedBox(width: 13),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamilyFallback: cjkFonts(entry.title),
                      fontSize: 16.5,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: colours.main,
                    ),
                  ),
                  if (entry.note.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: colours.main,
                      ),
                    ),
                  ],
                  const SizedBox(height: 3),
                  Text(
                    milestone != null
                        ? tr.daymarkDaysSince(
                            n: milestone,
                            date: plainDate(when!),
                          )
                        : never
                        ? tr.daymarkNoRecordYet
                        : plainDate(when),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colours.quiet,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
        final action = onReset == null
            ? trailing
            : TextButton(
                onPressed: onReset,
                style: TextButton.styleFrom(
                  backgroundColor: colours.wash,
                  foregroundColor: colours.count,
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: const StadiumBorder(),
                ),
                child: Text(tr.daymarkReset),
              );
        // Large text needs the whole width for the title.
        final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
        final figure = CountText(
          count: count,
          colours: colours,
          align: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        );
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stacked) ...[
                name,
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: never ? const SizedBox() : figure),
                    ?action,
                  ],
                ),
              ] else
                Row(
                  children: [
                    Expanded(child: name),
                    const SizedBox(width: 12),
                    if (!never)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 112),
                        child: figure,
                      ),
                    if (action != null) ...[
                      if (!never) const SizedBox(width: 12),
                      action,
                    ],
                  ],
                ),
              if (entry.style != CountStyle.number) ...[
                const SizedBox(height: 12),
                CountBar(
                  entry: entry,
                  controller: controller,
                  colours: colours,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
