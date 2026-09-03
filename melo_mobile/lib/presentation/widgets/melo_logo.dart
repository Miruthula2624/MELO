import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';

/// Signature MELO glowing equalizer waveform logo & mark.
class MeloLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final bool isGlowing;

  const MeloLogo({
    super.key,
    this.size = 40,
    this.showText = false,
    this.isGlowing = true,
  });

  @override
  Widget build(BuildContext context) {
    final iconWidget = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF0F0B1C),
        borderRadius: BorderRadius.circular(size * 0.28),
        boxShadow: isGlowing
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: size * 0.4,
                  spreadRadius: 1,
                  offset: const Offset(0, 2),
                ),
                BoxShadow(
                  color: AppColors.neonPink.withValues(alpha: 0.2),
                  blurRadius: size * 0.6,
                  spreadRadius: -2,
                ),
              ]
            : null,
        border: Border.all(
          color: const Color(0x33A78BFA),
          width: size * 0.03,
        ),
      ),
      padding: EdgeInsets.all(size * 0.2),
      child: CustomPaint(
        painter: _MeloWaveformPainter(),
      ),
    );

    if (!showText) return iconWidget;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        iconWidget,
        SizedBox(width: size * 0.3),
        ShaderMask(
          shaderCallback: (bounds) => AppColors.meloPrimaryGradient.createShader(bounds),
          child: Text(
            'MELO',
            style: TextStyle(
              fontSize: size * 0.65,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.5,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _MeloWaveformPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // 5 symmetrical vertical equalizer bars
    const barCount = 5;
    final barWidth = size.width / (barCount * 1.8);
    final spacing = (size.width - (barCount * barWidth)) / (barCount - 1);

    // Height multipliers for symmetrical equalizer curve [low, mid, peak, mid, low]
    const heightFactors = [0.35, 0.68, 1.0, 0.68, 0.35];

    final gradient = AppColors.meloWaveformGradient.createShader(
      Rect.fromLTWH(0, 0, size.width, size.height),
    );

    final paint = Paint()
      ..shader = gradient
      ..style = PaintingStyle.fill;

    for (int i = 0; i < barCount; i++) {
      final h = size.height * heightFactors[i];
      final x = i * (barWidth + spacing);
      final y = (size.height - h) / 2;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, h),
        Radius.circular(barWidth / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
