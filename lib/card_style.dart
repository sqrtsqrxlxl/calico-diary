import 'dart:math';
import 'package:flutter/material.dart';
import 'color_picker.dart';
import 'model.dart' show tagColors;
import 'theme.dart';

/// The text colours that stay readable on a card's own background.
class CardInk {
  const CardInk(this.main, this.quiet, this.count, this.wash);
  final Color main, quiet, count;

  /// A tint for a button sitting on the background.
  final Color wash;

  static CardInk get plain => CardInk(ink, muted, burgundy, roseWash);

  static CardInk on(Color fill) {
    const dark = Color(0xff1c1820);
    final l = fill.computeLuminance();
    final useWhite =
        1.05 / (l + .05) >= (l + .05) / (dark.computeLuminance() + .05);
    final base = useWhite ? Colors.white : dark;
    return CardInk(
      base,
      base.withValues(alpha: .86),
      base,
      base.withValues(alpha: .16),
    );
  }

  static const photo = CardInk(
    Colors.white,
    Color(0xf2ffffff),
    Colors.white,
    Color(0x38ffffff),
  );
}

/// What can be drawn behind a card's words. The Android widget draws the same.
const patterns = {
  'dots': 'Dots',
  'stripes': 'Stripes',
  'grid': 'Grid',
  'waves': 'Waves',
  'confetti': 'Confetti',
};

class PatternPainter extends CustomPainter {
  const PatternPainter(this.pattern, this.color);
  final String? pattern;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (!patterns.containsKey(pattern)) return;
    final fill = Paint()..color = color;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final w = size.width, h = size.height;
    canvas.clipRect(Offset.zero & size);
    switch (pattern) {
      case 'dots':
        for (var row = 0; row * 14 < h + 14; row++) {
          for (var x = row.isEven ? 7.0 : 14.0; x < w + 7; x += 14) {
            canvas.drawCircle(Offset(x, 7.0 + row * 14), 2, fill);
          }
        }
      case 'stripes':
        line.strokeWidth = 6;
        for (var x = -h; x < w + 18; x += 18) {
          canvas.drawLine(Offset(x, h + 3), Offset(x + h + 6, -3), line);
        }
      case 'grid':
        line.strokeWidth = 1.2;
        for (var x = 10.0; x < w; x += 20) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), line);
        }
        for (var y = 10.0; y < h; y += 20) {
          canvas.drawLine(Offset(0, y), Offset(w, y), line);
        }
      case 'waves':
        for (var y = 8.0; y < h + 8; y += 16) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x < w; x += 24) {
            path.quadraticBezierTo(x + 6, y - 7, x + 12, y);
            path.quadraticBezierTo(x + 18, y + 7, x + 24, y);
          }
          canvas.drawPath(path, line);
        }
      case 'confetti':
        // Scattered, but the same every time it is drawn.
        for (var row = 0; row * 22 < h; row++) {
          for (var col = 0; col * 22 < w; col++) {
            final n = (row * 7 + col * 13 + row * col * 3) % 16;
            canvas
              ..save()
              ..translate(
                col * 22.0 + 5 + n % 4 * 3.5,
                row * 22.0 + 5 + n ~/ 4 * 3.5,
              )
              ..rotate(n * pi / 8)
              ..drawRect(
                Rect.fromCenter(center: Offset.zero, width: 8, height: 3),
                fill,
              )
              ..restore();
          }
        }
    }
  }

  @override
  bool shouldRepaint(PatternPainter old) =>
      old.pattern != pattern || old.color != color;
}

/// The faint colour a pattern has on [fill], or on a plain card.
Color patternInk(Color? fill) => fill == null
    ? burgundy.withValues(alpha: .11)
    : CardInk.on(fill).main.withValues(alpha: .15);

/// A field that keeps one emoji, however many code points it is made of.
class EmojiField extends StatelessWidget {
  const EmojiField({
    super.key,
    required this.controller,
    required this.onChanged,
  });
  final TextEditingController controller;
  final VoidCallback onChanged;

  void _changed(String value) {
    final characters = value.trim().characters;
    final last = characters.isEmpty ? '' : characters.last;
    if (last != value) {
      controller.value = TextEditingValue(
        text: last,
        selection: TextSelection.collapsed(offset: last.length),
      );
    }
    onChanged();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 104,
    child: TextField(
      controller: controller,
      onChanged: _changed,
      style: const TextStyle(fontSize: 20),
      decoration: const InputDecoration(labelText: 'Emoji'),
    ),
  );
}

/// Swatches, with a mixer for any other colour.
class ColorField extends StatefulWidget {
  const ColorField({super.key, required this.value, required this.onChanged});
  final int? value;
  final ValueChanged<int?> onChanged;
  @override
  State<ColorField> createState() => _ColorFieldState();
}

class _ColorFieldState extends State<ColorField> {
  /// Kept apart from the value, which loses the hue of a grey.
  late HSLColor hsl = HSLColor.fromColor(
    Color(widget.value ?? tagColors.first),
  );
  bool mixing = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.value;
    final own = color != null && !tagColors.take(12).contains(color);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Swatch(
              label: 'No colour',
              selected: color == null,
              onTap: () {
                mixing = false;
                widget.onChanged(null);
              },
            ),
            for (final swatch in tagColors.take(12))
              Swatch(
                label: 'Colour ${swatch.toRadixString(16).substring(2)}',
                color: Color(swatch),
                selected: color == swatch,
                onTap: () {
                  hsl = HSLColor.fromColor(Color(swatch));
                  widget.onChanged(swatch);
                },
              ),
            Swatch(
              label: 'Mix a colour',
              icon: Icons.tune_rounded,
              color: own ? Color(color) : null,
              selected: own,
              onTap: () {
                final next = color ?? tagColors.first;
                mixing = !mixing;
                hsl = HSLColor.fromColor(Color(next));
                widget.onChanged(next);
              },
            ),
          ],
        ),
        if (mixing && color != null) ...[
          const SizedBox(height: 14),
          HslColorPicker(
            value: hsl,
            onChanged: (value) {
              hsl = value;
              widget.onChanged(value.toColor().toARGB32());
            },
          ),
        ],
      ],
    );
  }
}

/// The background patterns, each drawn on its own button.
class PatternField extends StatelessWidget {
  const PatternField({
    super.key,
    required this.value,
    required this.color,
    required this.onChanged,
  });
  final String? value;
  final int? color;
  final ValueChanged<String?> onChanged;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      Swatch(
        label: 'No pattern',
        color: color == null ? null : Color(color!),
        selected: !patterns.containsKey(value),
        onTap: () => onChanged(null),
      ),
      for (final pattern in patterns.entries)
        Swatch(
          label: pattern.value,
          color: color == null ? null : Color(color!),
          pattern: pattern.key,
          selected: value == pattern.key,
          onTap: () => onChanged(pattern.key),
        ),
    ],
  );
}

class Swatch extends StatelessWidget {
  const Swatch({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
    this.icon,
    this.pattern,
  });
  final String label;
  final Color? color;
  final IconData? icon;
  final String? pattern;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final fill = color ?? card;
    final mark = CardInk.on(fill).main;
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
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: fill, shape: BoxShape.circle),
            foregroundDecoration: color == null || pattern != null
                ? BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: sandDeep),
                  )
                : null,
            child: CustomPaint(
              painter: pattern == null
                  ? null
                  : PatternPainter(pattern, mark.withValues(alpha: .3)),
              child: selected
                  ? Icon(Icons.check_rounded, size: 19, color: mark)
                  : icon != null
                  ? Icon(icon, size: 19, color: mark)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
