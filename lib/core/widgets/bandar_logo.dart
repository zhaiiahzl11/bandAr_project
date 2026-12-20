import 'package:flutter/material.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_typography.dart';

/// Brand mark: asset logo with vector fallback + wordmark.
class BandArLogo extends StatelessWidget {
  const BandArLogo({
    super.key,
    this.size = AppSpacing.logoDefault,
    this.showWordmark = true,
    this.wordmarkColor,
    this.compact = false,
  });

  final double size;
  final bool showWordmark;
  final Color? wordmarkColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _LogoMark(size: size),
        if (showWordmark) ...[
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
          Text(
            AppConstants.appName,
            style: AppTypography.brandMark(
              fontSize: compact
                  ? AppTypography.brandCompact
                  : AppTypography.brand,
              color: wordmarkColor ?? context.bandar.ink,
            ),
          ),
        ],
      ],
    );
  }
}

class _LogoMark extends StatelessWidget {
  const _LogoMark({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.22),
        child: Image.asset(
          AppConstants.logoAsset,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => CustomPaint(
            painter: const _BandArMarkPainter(),
            size: Size.square(size),
          ),
        ),
      ),
    );
  }
}

/// Vector fallback: charcoal badge with orange soundwave + cream mic.
class _BandArMarkPainter extends CustomPainter {
  const _BandArMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final RRect badge = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.width * 0.22),
    );
    canvas.drawRRect(badge, Paint()..color = AppColors.charcoalElevated);

    final double cx = size.width * 0.5;
    final double cy = size.height * 0.52;
    final Paint wavePaint = Paint()
      ..color = AppColors.orange
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.055
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 4; i++) {
      final double amp = size.height * (0.10 + i * 0.05);
      final Path wave = Path()
        ..moveTo(size.width * 0.22, cy)
        ..cubicTo(
          size.width * 0.34,
          cy - amp,
          size.width * 0.46,
          cy + amp,
          size.width * 0.58,
          cy,
        )
        ..cubicTo(
          size.width * 0.68,
          cy - amp * 0.55,
          size.width * 0.74,
          cy + amp * 0.35,
          size.width * 0.82,
          cy,
        );
      canvas.drawPath(wave, wavePaint);
    }

    final Paint micPaint = Paint()..color = AppColors.cream;
    final RRect capsule = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx - size.width * 0.18, cy),
        width: size.width * 0.14,
        height: size.height * 0.28,
      ),
      Radius.circular(size.width * 0.08),
    );
    canvas.drawRRect(capsule, micPaint);
    canvas.drawLine(
      Offset(cx - size.width * 0.18, cy + size.height * 0.16),
      Offset(cx - size.width * 0.18, cy + size.height * 0.24),
      Paint()
        ..color = AppColors.cream
        ..strokeWidth = size.width * 0.035
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      Offset(cx - size.width * 0.24, cy + size.height * 0.24),
      Offset(cx - size.width * 0.12, cy + size.height * 0.24),
      Paint()
        ..color = AppColors.cream
        ..strokeWidth = size.width * 0.035
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
