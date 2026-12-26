import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

class HslColorPicker extends StatelessWidget {
  const HslColorPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });
  final HSLColor value;
  final ValueChanged<HSLColor> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Text(
            tr.sharedS(s: '${(value.saturation * 100).round()}'),
            style: TextStyle(fontSize: 11, color: muted),
          ),
          const Spacer(),
          Text(
            tr.sharedL(l: '${(value.lightness * 100).round()}'),
            style: TextStyle(fontSize: 11, color: muted),
          ),
        ],
      ),
      const SizedBox(height: 6),
      CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => onChanged(
            value.withSaturation((value.saturation - 0.01).clamp(0, 1)),
          ),
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => onChanged(
            value.withSaturation((value.saturation + 0.01).clamp(0, 1)),
          ),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => onChanged(
            value.withLightness((value.lightness + 0.01).clamp(0, 1)),
          ),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => onChanged(
            value.withLightness((value.lightness - 0.01).clamp(0, 1)),
          ),
        },
        child: Focus(
          child: Semantics(
            label: tr.sharedSaturationAndLightness,
            value: tr.colourDescription(
              s: '${(value.saturation * 100).round()}',
              l: '${(value.lightness * 100).round()}',
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                void select(Offset position) => onChanged(
                  value
                      .withSaturation(
                        (position.dx / constraints.maxWidth).clamp(0, 1),
                      )
                      .withLightness((1 - position.dy / 176).clamp(0, 1)),
                );
                return GestureDetector(
                  key: const ValueKey('hsl-plane'),
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    Focus.of(context).requestFocus();
                    select(details.localPosition);
                  },
                  onPanStart: (details) => select(details.localPosition),
                  onPanUpdate: (details) => select(details.localPosition),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CustomPaint(
                      size: Size(constraints.maxWidth, 176),
                      painter: _HslPlane(value),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Text(tr.sharedHue, style: TextStyle(fontSize: 12, color: muted)),
          Expanded(
            child: Semantics(
              label: tr.sharedHue,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 10,
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      gradient: LinearGradient(
                        colors: [
                          for (var hue = 0; hue <= 360; hue += 60)
                            HSLColor.fromAHSL(
                              1,
                              hue.toDouble(),
                              1,
                              0.5,
                            ).toColor(),
                        ],
                      ),
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 10,
                      activeTrackColor: Colors.transparent,
                      inactiveTrackColor: Colors.transparent,
                      thumbColor: HSLColor.fromAHSL(
                        1,
                        value.hue,
                        1,
                        0.5,
                      ).toColor(),
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 8,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 16,
                      ),
                    ),
                    child: Slider(
                      key: const ValueKey('hsl-hue'),
                      value: value.hue,
                      min: 0,
                      max: 360,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      semanticFormatterCallback: (hue) =>
                          tr.sharedDegrees(h: '${hue.round()}'),
                      onChanged: (hue) => onChanged(value.withHue(hue)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _HslPlane extends CustomPainter {
  const _HslPlane(this.value);
  final HSLColor value;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    // At fixed lightness and hue, RGB components vary linearly with saturation.
    for (var row = 0; row < size.height.ceil(); row++) {
      final lightness = (1 - (row + 0.5) / size.height).clamp(0.0, 1.0);
      final rect = Rect.fromLTWH(0, row.toDouble(), size.width, 1);
      paint.shader = LinearGradient(
        colors: [
          HSLColor.fromAHSL(1, value.hue, 0, lightness).toColor(),
          HSLColor.fromAHSL(1, value.hue, 1, lightness).toColor(),
        ],
      ).createShader(rect);
      canvas.drawRect(rect, paint);
    }
    paint.shader = null;
    final position = Offset(
      value.saturation * size.width,
      (1 - value.lightness) * size.height,
    );
    canvas.drawCircle(
      position,
      7,
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.black87,
    );
    canvas.drawCircle(
      position,
      7,
      paint
        ..strokeWidth = 1.5
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(_HslPlane oldDelegate) => oldDelegate.value != value;
}
