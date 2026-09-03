import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Luminous animated equalizer bars for active playback indicators.
class AnimatedEqualizer extends StatefulWidget {
  final bool isPlaying;
  final double size;
  final Color? color;
  final Gradient? gradient;

  const AnimatedEqualizer({
    super.key,
    required this.isPlaying,
    this.size = 20,
    this.color,
    this.gradient,
  });

  @override
  State<AnimatedEqualizer> createState() => _AnimatedEqualizerState();
}

class _AnimatedEqualizerState extends State<AnimatedEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveGradient = widget.gradient ?? AppColors.meloWaveformGradient;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _EqualizerPainter(
              progress: _controller.value,
              isPlaying: widget.isPlaying,
              color: widget.color,
              gradient: effectiveGradient,
            ),
          );
        },
      ),
    );
  }
}

class _EqualizerPainter extends CustomPainter {
  final double progress;
  final bool isPlaying;
  final Color? color;
  final Gradient gradient;

  _EqualizerPainter({
    required this.progress,
    required this.isPlaying,
    this.color,
    required this.gradient,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const barCount = 4;
    final barWidth = size.width / (barCount * 1.6);
    final spacing = (size.width - (barCount * barWidth)) / (barCount - 1);

    final paint = Paint()..style = PaintingStyle.fill;
    if (color != null) {
      paint.color = color!;
    } else {
      paint.shader = gradient.createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    }

    // Sine-phase offsets for dynamic rhythm
    final phases = [0.0, 0.4, 0.8, 0.2];

    for (int i = 0; i < barCount; i++) {
      double heightFactor;
      if (isPlaying) {
        final phase = phases[i];
        final val = sin((progress * 2 * pi) + (phase * 2 * pi));
        heightFactor = 0.25 + (val.abs() * 0.75);
      } else {
        heightFactor = 0.2;
      }

      final h = size.height * heightFactor;
      final x = i * (barWidth + spacing);
      final y = size.height - h;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, h),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _EqualizerPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.isPlaying != isPlaying;
  }
}
