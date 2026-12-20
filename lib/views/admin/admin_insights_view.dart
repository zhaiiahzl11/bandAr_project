import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/report_download.dart';
import '../../core/utils/studio_analytics.dart';
import '../../core/utils/studio_report_pdf.dart';
import '../../models/booking_model.dart';
import '../../models/studio_report_model.dart';
import 'widgets/admin_ui.dart';

class AdminInsightsView extends StatefulWidget {
  const AdminInsightsView({super.key});

  @override
  State<AdminInsightsView> createState() => _AdminInsightsViewState();
}

class _AdminInsightsViewState extends State<AdminInsightsView> {
  int _days = 7;
  int? _selectedIndex;

  List<BookingModel> _inRange(List<BookingModel> bookings) {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: _days - 1));
    final DateTime end = DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 1));
    return bookings
        .where(
          (BookingModel booking) =>
              !booking.startAt.toLocal().isBefore(start) &&
              booking.startAt.toLocal().isBefore(end),
        )
        .toList();
  }

  Future<void> _export(List<BookingModel> bookings) async {
    final DateTime now = DateTime.now();
    final DateTime start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: _days - 1));
    final StudioReportModel report = StudioAnalytics.buildReport(
      start: start,
      end: now,
      bookings: bookings,
    );
    final String studioName =
        context.read<AdminStudioController>().studio?.name ?? 'Studio';
    try {
      final String message = await exportReportPdf(
        'bandar-insights-$_days.pdf',
        studioReportPdf(report, studioName: studioName),
      );
      if (!mounted) return;
      ToastService.success(context, message);
    } catch (_) {
      if (!mounted) return;
      ToastService.error(context, 'Could not export the PDF report.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminBookingController controller = context
        .watch<AdminBookingController>();
    final List<BookingModel> ranged = _inRange(controller.bookings);
    final StudioAnalyticsSnapshot stats = StudioAnalytics.fromBookings(
      ranged,
      trendDays: _days > 30 ? 30 : _days,
    );
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Map<int, int> peaks = <int, int>{};
    for (final BookingModel booking in ranged) {
      if (!StudioAnalytics.isConfirmed(booking) &&
          booking.status != BookingStatus.noShow) {
        continue;
      }
      final int hour = booking.startAt.toLocal().hour;
      peaks[hour] = (peaks[hour] ?? 0) + 1;
    }
    final int peakMax = peaks.values.fold<int>(
      0,
      (int max, int value) => value > max ? value : max,
    );

    final List<MapEntry<int, int>> peakEntries = peaks.entries.toList()
      ..sort(
        (MapEntry<int, int> a, MapEntry<int, int> b) => a.key.compareTo(b.key),
      );
    final int? selectedIndex =
        _selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < stats.trends.length
        ? _selectedIndex
        : null;

    return AdminPageScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                tooltip: 'Back',
                onPressed: () => context.go(AppRoutes.adminHome),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(child: Text('Insights', style: textTheme.headlineSmall)),
              AppButton(
                label: 'Export',
                expanded: false,
                variant: AppButtonVariant.secondary,
                onPressed: () => _export(ranged),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            children: <Widget>[
              for (final int days in <int>[7, 30, 90])
                AppChip(
                  label: '${days}d',
                  selected: _days == days,
                  onTap: () => setState(() {
                    _days = days;
                    _selectedIndex = null;
                  }),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (controller.isLoading)
            const LoadingSkeleton(lines: 6)
          else if (ranged.isEmpty)
            const EmptyState(
              title: 'No bookings in this range',
              message: 'Confirmed sessions and payments will appear here.',
              icon: Icons.insights_outlined,
            )
          else ...<Widget>[
            KpiWrap(
              children: <Widget>[
                KpiCard(label: 'Bookings', value: stats.totalBookings),
                KpiCard(
                  label: 'Revenue',
                  value: stats.totalRevenue,
                  money: true,
                ),
                KpiCard(label: 'Pending', value: stats.pendingBookings),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Booking trend', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              selectedIndex == null
                  ? 'Tap a bar to see that day’s count.'
                  : '${DateTimeUtils.formatGroupDate(stats.trends[selectedIndex].day)} · ${stats.trends[selectedIndex].count} bookings',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: AppSpacing.chartHeight,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  for (int i = 0; i < stats.trends.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        label:
                            '${DateTimeUtils.formatGroupDate(stats.trends[i].day)}, ${stats.trends[i].count} bookings',
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedIndex = i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xxs,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: <Widget>[
                                if (selectedIndex == i)
                                  Text(
                                    '${stats.trends[i].count}',
                                    style: textTheme.labelSmall,
                                  ),
                                const SizedBox(height: AppSpacing.xxs),
                                AnimatedContainer(
                                  duration: AppMotion.normal,
                                  height:
                                      8 +
                                      (stats.trends[i].count /
                                          (stats.trends
                                              .map(
                                                (BookingTrendPoint p) =>
                                                    p.count,
                                              )
                                              .fold<int>(
                                                1,
                                                (int max, int value) =>
                                                    value > max ? value : max,
                                              )) *
                                          120),
                                  decoration: BoxDecoration(
                                    color: selectedIndex == i
                                        ? AppColors.orange
                                        : context.bandar.soft,
                                    borderRadius: BorderRadius.circular(
                                      AppSpacing.radiusXs,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Peak hours', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (peaks.isEmpty)
              const EmptyState(
                title: 'No peak hours yet',
                message: 'Confirmed sessions will fill this chart.',
              )
            else
              ...peakEntries.map((MapEntry<int, int> entry) {
                final double ratio = peakMax == 0 ? 0 : entry.value / peakMax;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: Row(
                    children: <Widget>[
                      SizedBox(
                        width: AppSpacing.xxxl,
                        child: Text(
                          '${entry.key.toString().padLeft(2, '0')}:00',
                          style: textTheme.labelSmall,
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: AppSpacing.sm,
                            color: AppColors.orange,
                            backgroundColor: context.bandar.soft,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text('${entry.value}', style: textTheme.labelMedium),
                    ],
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }
}
