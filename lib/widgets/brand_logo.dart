import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

class BudgetlyLogo extends StatelessWidget {
  const BudgetlyLogo({
    super.key,
    this.size = 84,
    this.showShadow = true,
  });

  final double size;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final radius = size * 0.28;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppColors.brandLogoGradient,
        ),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.30),
                  blurRadius: size * 0.34,
                  offset: Offset(0, size * 0.14),
                ),
              ]
            : null,
        border: Border.all(
          color: AppColors.pureWhite.withValues(alpha: 0.28),
          width: size >= 48 ? 1.4 : 1.0,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: CustomPaint(
          painter: _BudgetlyMarkPainter(),
        ),
      ),
    );
  }
}

class _BudgetlyMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final sheenPaint = Paint()
      ..color = AppColors.pureWhite.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;
    final sheenPath = Path()
      ..moveTo(w * 0.56, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.44)
      ..lineTo(w * 0.64, h * 0.78)
      ..close();
    canvas.drawPath(sheenPath, sheenPaint);

    final letterPaint = Paint()
      ..color = AppColors.pureWhite
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = (w * 0.095).clamp(2.2, 10.0);

    final letterPath = Path()
      ..moveTo(w * 0.34, h * 0.27)
      ..lineTo(w * 0.34, h * 0.73)
      ..moveTo(w * 0.34, h * 0.27)
      ..lineTo(w * 0.53, h * 0.27)
      ..cubicTo(
        w * 0.67,
        h * 0.27,
        w * 0.67,
        h * 0.49,
        w * 0.52,
        h * 0.49,
      )
      ..lineTo(w * 0.34, h * 0.49)
      ..lineTo(w * 0.55, h * 0.49)
      ..cubicTo(
        w * 0.71,
        h * 0.49,
        w * 0.71,
        h * 0.73,
        w * 0.54,
        h * 0.73,
      )
      ..lineTo(w * 0.34, h * 0.73);
    canvas.drawPath(letterPath, letterPaint);

    final coinPaint = Paint()
      ..color = AppColors.brandAccentMint
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(w * 0.73, h * 0.27),
      (w * 0.058).clamp(1.6, 6.0),
      coinPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
