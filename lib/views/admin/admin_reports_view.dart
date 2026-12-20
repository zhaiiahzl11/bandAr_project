import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_booking_controller.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/report_download.dart';
import '../../core/utils/studio_analytics.dart';
import '../../core/utils/studio_report_pdf.dart';
import '../../core/widgets/app_ui.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking_model.dart';
import '../../models/studio_report_model.dart';
import 'widgets/admin_ui.dart';

class AdminReportsView extends StatefulWidget {
  const AdminReportsView({super.key});

  @override
  State<AdminReportsView> createState() => _AdminReportsViewState();
}

class _AdminReportsViewState extends State<AdminReportsView> {
  ReportPeriod _period = ReportPeriod.monthly;
  DateTime _start = DateTime.now().subtract(const Duration(days: 30));
  DateTime _end = DateTime.now();

  Future<void> _pickStart() async {
    final DateTime? picked = await DialogService.pickDate(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _start = picked;
        _period = ReportPeriod.custom;
      });
    }
  }

  Future<void> _pickEnd() async {
    final DateTime? picked = await DialogService.pickDate(
      context: context,
      initialDate: _end,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _end = picked;
        _period = ReportPeriod.custom;
      });
    }
  }

  Future<void> _generate() async {
    final ReportDateRange range = reportRangeFor(
      _period,
      customStart: _start,
      customEnd: _end,
    );
    setState(() {
      _start = range.start;
      _end = range.end;
    });
    final AdminBookingController controller = context
        .read<AdminBookingController>();
    final bool ok = await controller.loadReport(
      start: range.start,
      end: range.end,
    );
    if (!mounted) return;
    if (!ok && controller.errorMessage != null) {
      showAppToast(context, controller.errorMessage!);
    } else if (ok) {
      showAppToast(context, 'Report generated.');
    }
  }

  Future<void> _export(StudioReportModel report) async {
    final String stamp =
        '${report.start.year}${report.start.month.toString().padLeft(2, '0')}${report.start.day.toString().padLeft(2, '0')}';
    try {
      final String message = await exportReportPdf(
        'bandar-report-$stamp.pdf',
        studioReportPdf(report),
      );
      if (!mounted) return;
      showAppToast(context, message);
    } catch (_) {
      if (!mounted) return;
      showAppToast(context, 'Could not export the PDF report.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminBookingController controller = context
        .watch<AdminBookingController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioReportModel? report = controller.report;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      children: [
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Widget period = DropdownButtonFormField<ReportPeriod>(
              // ignore: deprecated_member_use
              value: _period,
              decoration: const InputDecoration(labelText: 'Period'),
              items: const <DropdownMenuItem<ReportPeriod>>[
                DropdownMenuItem<ReportPeriod>(
                  value: ReportPeriod.daily,
                  child: Text('Daily'),
                ),
                DropdownMenuItem<ReportPeriod>(
                  value: ReportPeriod.weekly,
                  child: Text('Weekly'),
                ),
                DropdownMenuItem<ReportPeriod>(
                  value: ReportPeriod.monthly,
                  child: Text('Monthly'),
                ),
                DropdownMenuItem<ReportPeriod>(
                  value: ReportPeriod.custom,
                  child: Text('Custom'),
                ),
              ],
              onChanged: (ReportPeriod? period) {
                if (period == null) return;
                setState(() => _period = period);
                if (period != ReportPeriod.custom) {
                  _generate();
                }
              },
            );
            final Widget generate = SizedBox(
              width: constraints.maxWidth < AppSpacing.stackBreakpoint
                  ? double.infinity
                  : AppSpacing.statTile,
              child: AppButton(
                label: 'Generate',
                isLoading: controller.isSubmitting,
                onPressed: _generate,
              ),
            );
            if (constraints.maxWidth < AppSpacing.stackBreakpoint) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  period,
                  const SizedBox(height: AppSpacing.sm),
                  Align(alignment: Alignment.centerRight, child: generate),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: period),
                const SizedBox(width: AppSpacing.sm),
                generate,
              ],
            );
          },
        ),
        if (_period == ReportPeriod.custom) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'From ${DateTimeUtils.formatDate(_start)}',
                  variant: AppButtonVariant.secondary,
                  onPressed: _pickStart,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: AppButton(
                  label: 'To ${DateTimeUtils.formatDate(_end)}',
                  variant: AppButtonVariant.secondary,
                  onPressed: _pickEnd,
                ),
              ),
            ],
          ),
        ],
        if (report == null && !controller.isSubmitting) ...[
          const SizedBox(height: AppSpacing.xl),
          const EmptyState(
            title: 'No report yet',
            message: 'Choose a period and generate a report.',
            icon: Icons.assessment_outlined,
          ),
        ],
        if (report != null) ...[
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${DateTimeUtils.formatDate(report.start)} – ${DateTimeUtils.formatDate(report.end)}',
                  style: textTheme.titleSmall,
                ),
              ),
              AppButton(
                label: 'Export',
                variant: AppButtonVariant.secondary,
                expanded: false,
                onPressed: () => _export(report),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Booking summary', style: textTheme.titleMedium),
          AppKeyValue(label: 'Total bookings', value: '${report.totalCount}'),
          const AdminHairline(),
          AppKeyValue(label: 'Confirmed', value: '${report.confirmedCount}'),
          const AdminHairline(),
          AppKeyValue(label: 'Pending', value: '${report.pendingCount}'),
          const AdminHairline(),
          AppKeyValue(label: 'Cancelled', value: '${report.cancelledCount}'),
          const AdminHairline(),
          AppKeyValue(label: 'Completed', value: '${report.completedCount}'),
          const SizedBox(height: AppSpacing.lg),
          Text('Payment summary', style: textTheme.titleMedium),
          AppKeyValue(label: 'Paid transactions', value: '${report.paidCount}'),
          const AdminHairline(),
          AppKeyValue(
            label: 'Pending payments',
            value: '${report.pendingPaymentCount}',
          ),
          const AdminHairline(),
          AppKeyValue(
            label: 'Verified revenue',
            value: DateTimeUtils.formatMoney(report.amountPaid),
            emphasize: true,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Bookings in range', style: textTheme.titleMedium),
          if (report.bookings.isEmpty)
            const AdminEmptyNote('No bookings in this period.')
          else
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool wide =
                    constraints.maxWidth >= AppSpacing.tableBreakpoint;
                return Column(
                  children: [
                    if (wide) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Musician',
                                style: textTheme.labelMedium?.copyWith(
                                  color: context.bandar.muted,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 4,
                              child: Text(
                                'Session',
                                style: textTheme.labelMedium?.copyWith(
                                  color: context.bandar.muted,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: AppSpacing.tableColSm,
                              child: Text(
                                'Amount',
                                textAlign: TextAlign.right,
                                style: textTheme.labelMedium?.copyWith(
                                  color: context.bandar.muted,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            SizedBox(
                              width: AppSpacing.tableColMd,
                              child: Text(
                                'Status',
                                textAlign: TextAlign.right,
                                style: textTheme.labelMedium?.copyWith(
                                  color: context.bandar.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const AdminHairline(),
                    ],
                    ...report.bookings.map((BookingModel booking) {
                      return Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.sm,
                            ),
                            child: wide
                                ? Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          booking.musicianName,
                                          style: textTheme.titleSmall,
                                        ),
                                      ),
                                      Expanded(
                                        flex: 4,
                                        child: Text(
                                          '${booking.roomName} · ${DateTimeUtils.formatStudioDateTime(booking.startAt)}',
                                          style: textTheme.bodySmall,
                                        ),
                                      ),
                                      SizedBox(
                                        width: AppSpacing.tableColSm,
                                        child: Text(
                                          DateTimeUtils.formatMoney(
                                            booking.total,
                                          ),
                                          textAlign: TextAlign.right,
                                          style: textTheme.titleSmall,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.md),
                                      SizedBox(
                                        width: AppSpacing.tableColMd,
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: StatusChip(
                                            status: booking.status,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              booking.musicianName,
                                              style: textTheme.titleSmall,
                                            ),
                                            Text(
                                              '${booking.roomName} · ${DateTimeUtils.formatStudioDateTime(booking.startAt)}',
                                              style: textTheme.bodySmall,
                                            ),
                                            Text(
                                              DateTimeUtils.formatMoney(
                                                booking.total,
                                              ),
                                              style: textTheme.titleSmall,
                                            ),
                                          ],
                                        ),
                                      ),
                                      StatusChip(status: booking.status),
                                    ],
                                  ),
                          ),
                          const AdminHairline(),
                        ],
                      );
                    }),
                  ],
                );
              },
            ),
        ],
      ],
    );
  }
}
