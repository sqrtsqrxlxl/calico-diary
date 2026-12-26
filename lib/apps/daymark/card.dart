import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../calendar.dart';
import '../../theme.dart';
import 'controller.dart';
import 'model.dart';

/// The text colours that stay readable on a daymark's background.
class DaymarkInk {
  const DaymarkInk(this.main, this.quiet, this.count, this.wash);
  final Color main, quiet, count;

  /// A tint for a button sitting on the background.
  final Color wash;

  static DaymarkInk get plain => DaymarkInk(ink, muted, burgundy, roseWash);

  static DaymarkInk on(Color fill) {
    const dark = Color(0xff1c1820);
    final l = fill.computeLuminance();
    final useWhite =
        1.05 / (l + .05) >= (l + .05) / (dark.computeLuminance() + .05);
    final base = useWhite ? Colors.white : dark;
    return DaymarkInk(
      base,
      base.withValues(alpha: .86),
      base,
      base.withValues(alpha: .16),
    );
  }

  static const photo = DaymarkInk(
    Colors.white,
    Color(0xf2ffffff),
    Colors.white,
    Color(0x38ffffff),
  );
}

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
  final Widget Function(BuildContext context, DaymarkInk ink) builder;
  final VoidCallback? onTap;
  final double radius;
  final bool highlight;

  Widget _surface(BuildContext context, ImageProvider? picture) {
    final fill = entry.color == null ? null : Color(entry.color!);
    final colours = picture != null
        ? DaymarkInk.photo
        : fill != null
        ? DaymarkInk.on(fill)
        : DaymarkInk.plain;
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
  final DaymarkInk colours;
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
        Text(
          count.big,
          style: TextStyle(
            fontSize: RegExp(r'^\d').hasMatch(count.big) ? size : size * .75,
            height: 1.1,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.6,
            color: colours.count,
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
    this.onRecord,
    this.trailing,
  });
  final Daymark entry;
  final DaymarkController controller;
  final VoidCallback? onTap, onRecord;

  /// Shown last on the row, such as a Restore button.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final clock = controller.clock;
    final today = clock.today();
    final milestone = entry.milestoneToday(today);
    final when = entry.isDate
        ? entry.occurrence(today)
        : entry.latest == null
        ? null
        : dayOf(clock.local(entry.latest!.at));
    final count = entry.count(clock);
    final never = !entry.isDate && when == null;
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
                      fontSize: 16.5,
                      height: 1.25,
                      fontWeight: FontWeight.w800,
                      color: colours.main,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    milestone != null
                        ? '$milestone days since ${plainDate(when!)}'
                        : when == null
                        ? 'Not yet'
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
        final action = onRecord == null
            ? trailing
            : never
            ? FilledButton(
                onPressed: onRecord,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Record now'),
              )
            : IconButton(
                tooltip: 'Record now',
                onPressed: onRecord,
                style: IconButton.styleFrom(
                  backgroundColor: colours.wash,
                  foregroundColor: colours.count,
                  fixedSize: const Size(44, 44),
                ),
                icon: const Icon(Icons.check_rounded, size: 23),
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
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    name,
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (!never) Expanded(child: figure),
                        if (action != null)
                          never ? Flexible(child: action) : action,
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: name),
                    const SizedBox(width: 12),
                    if (!never)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 104),
                        child: figure,
                      ),
                    if (action != null) ...[
                      if (!never) const SizedBox(width: 12),
                      action,
                    ],
                  ],
                ),
        );
      },
    );
  }
}
