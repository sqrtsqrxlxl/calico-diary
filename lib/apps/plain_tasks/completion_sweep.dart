import 'dart:math' as math;
import 'package:flutter/material.dart';

class CompletionSweep extends StatefulWidget {
  const CompletionSweep({super.key, required this.done, required this.child});
  final bool done;
  final Widget child;
  @override
  State<CompletionSweep> createState() => _CompletionSweepState();
}

class _CompletionSweepState extends State<CompletionSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );
  @override
  void didUpdateWidget(CompletionSweep oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.done &&
        widget.done &&
        !MediaQuery.disableAnimationsOf(context)) {
      animation.forward(from: 0);
    }
    if (!widget.done) animation.reset();
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(11),
    child: Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: animation,
              builder: (context, _) =>
                  CustomPaint(painter: _SweepPainter(animation.value)),
            ),
          ),
        ),
      ],
    ),
  );
}

class _SweepPainter extends CustomPainter {
  _SweepPainter(this.progress);
  final double progress;
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final eased = Curves.easeOutCubic.transform(progress);
    canvas.drawCircle(
      Offset(20, size.height / 2),
      math.sqrt(size.width * size.width + size.height * size.height) * eased,
      Paint()
        ..color = const Color(
          0xFF789D73,
        ).withValues(alpha: .24 * (1 - progress)),
    );
  }

  @override
  bool shouldRepaint(_SweepPainter oldDelegate) =>
      progress != oldDelegate.progress;
}
