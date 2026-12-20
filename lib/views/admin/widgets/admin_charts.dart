import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/studio_analytics.dart';

class AdminTrendChart extends StatelessWidget {
  const AdminTrendChart({super.key, required this.points});

  final List<BookingTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final int maxCount = points.fold<int>(
      0,
      (int max, BookingTrendPoint point) =>
          point.count > max ? point.count : max,
    );
    return SizedBox(
      height: AppSpacing.chartHeight,
      child: CustomPaint(
        painter: _TrendPainter(
          points: points,
          maxCount: maxCount == 0 ? 1 : maxCount,
          barColor: AppColors.orange,
          trackColor: context.bandar.soft,
          axisColor: context.bandar.border,
          labelColor: context.bandar.muted,
          labelStyle: AppTypography.chartLabelStyle(context.bandar.muted),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.maxCount,
    required this.barColor,
    required this.trackColor,
    required this.axisColor,
    required this.labelColor,
    required this.labelStyle,
  });

  final List<BookingTrendPoint> points;
  final int maxCount;
  final Color barColor;
  final Color trackColor;
  final Color axisColor;
  final Color labelColor;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final Paint axis = Paint()
      ..color = axisColor
      ..strokeWidth = AppSpacing.hairline;
    final double baseline = size.height - AppSpacing.lg;
    canvas.drawLine(Offset(0, baseline), Offset(size.width, baseline), axis);

    final double slot = size.width / points.length;
    final Paint track = Paint()..color = trackColor;
    final Paint bar = Paint()..color = barColor;
    for (int i = 0; i < points.length; i++) {
      final double height =
          (points[i].count / maxCount) * (baseline - AppSpacing.sm);
      final double left = i * slot + slot * 0.28;
      final double width = slot * 0.44;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left, AppSpacing.xs, width, baseline - AppSpacing.xs),
          const Radius.circular(AppSpacing.xxs),
        ),
        track,
      );
      if (height > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(left, baseline - height, width, height),
            const Radius.circular(AppSpacing.xxs),
          ),
          bar,
        );
      }
    }

    final TextPainter label = TextPainter(textDirection: TextDirection.ltr);
    void drawLabel(String text, double x) {
      label.text = TextSpan(text: text, style: labelStyle);
      label.layout();
      label.paint(canvas, Offset(x, baseline + AppSpacing.xs));
    }

    drawLabel('${points.first.day.month}/${points.first.day.day}', 0);
    final BookingTrendPoint last = points.last;
    label.text = TextSpan(
      text: '${last.day.month}/${last.day.day}',
      style: labelStyle,
    );
    label.layout();
    label.paint(
      canvas,
      Offset(size.width - label.width, baseline + AppSpacing.xs),
    );
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.points != points || oldDelegate.maxCount != maxCount;
  }
}

class AdminStatusBars extends StatelessWidget {
  const AdminStatusBars({super.key, required this.rows});

  final List<(String, int, Color)> rows;

  @override
  Widget build(BuildContext context) {
    final int max = rows.fold<int>(
      1,
      (int current, (String, int, Color) row) =>
          row.$2 > current ? row.$2 : current,
    );
    return Column(
      children: [
        for (final (String, int, Color) row in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Row(
              children: [
                SizedBox(
                  width: AppSpacing.chartLabelWidth,
                  child: Text(
                    row.$1,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
                    child: LinearProgressIndicator(
                      value: row.$2 / max,
                      minHeight: AppSpacing.xs,
                      color: row.$3,
                      backgroundColor: context.bandar.soft,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: AppSpacing.chartValueWidth,
                  child: Text(
                    '${row.$2}',
                    textAlign: TextAlign.right,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
