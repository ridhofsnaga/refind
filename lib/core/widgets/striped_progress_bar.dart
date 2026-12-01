import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Progress bar berbentuk pill dengan garis diagonal ungu/gelap sesuai referensi desain.
class StripedProgressBar extends StatelessWidget {
  const StripedProgressBar({
    super.key,
    required this.progress,
    this.height = 12,
    this.trackColor,
    this.fillColor = AppColors.violet,
    this.stripeColor = const Color(0xFF9E7BFF),
  });

  final double progress;
  final double height;
  final Color? trackColor;
  final Color fillColor;
  final Color stripeColor;

  @override
  Widget build(BuildContext context) {
    final clamped = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor ?? AppColors.inkOnLime.withValues(alpha: 0.14),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0, end: clamped),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: value,
              child: CustomPaint(
                painter: _DiagonalStripePainter(
                  fillColor: fillColor,
                  stripeColor: stripeColor,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DiagonalStripePainter extends CustomPainter {
  _DiagonalStripePainter({
    required this.fillColor,
    required this.stripeColor,
  });

  final Color fillColor;
  final Color stripeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()..color = fillColor;
    canvas.drawRect(Offset.zero & size, bgPaint);

    final stripePaint = Paint()
      ..color = stripeColor.withValues(alpha: 0.45)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    const spacing = 10.0;
    for (double x = -size.height; x < size.width + size.height; x += spacing) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        stripePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DiagonalStripePainter oldDelegate) {
    return oldDelegate.fillColor != fillColor ||
        oldDelegate.stripeColor != stripeColor;
  }
}
