import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/report_download.dart';
import '../../core/utils/studio_report_pdf.dart';
import '../../models/platform_report_model.dart';
import '../shell/app_page_scaffold.dart';

class SuperAdminReportsView extends StatefulWidget {
  const SuperAdminReportsView({super.key});

  @override
  State<SuperAdminReportsView> createState() => _SuperAdminReportsViewState();
}

class _SuperAdminReportsViewState extends State<SuperAdminReportsView> {
  DateTime _start = DateTime.now().subtract(const Duration(days: 30));
  DateTime _end = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SuperAdminController>().startWatching();
    });
  }

  Future<void> _pickStart() async {
    final DateTime? picked = await DialogService.pickDate(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final DateTime? picked = await DialogService.pickDate(
      context: context,
      initialDate: _end,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _end = picked);
  }

  Future<void> _export(PlatformReportModel report) async {
    final String stamp =
        '${report.start.year}${report.start.month.toString().padLeft(2, '0')}${report.start.day.toString().padLeft(2, '0')}';
    try {
      final String message = await exportReportPdf(
        'bandar-platform-$stamp.pdf',
        platformReportPdf(report),
      );
      if (!mounted) return;
      ToastService.success(context, message);
    } catch (_) {
      if (!mounted) return;
      ToastService.show(
        context,
        'Could not export the PDF report.',
        kind: ToastKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final PlatformReportModel? report = controller.report;

    return AppPageScaffold(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.sm,
          AppSpacing.pageGutter,
          AppSpacing.xl,
        ),
        children: [
          AppBackHeader(title: 'Platform reports', onBack: () => context.pop()),
          Text(
            'Platform-wide booking volume, revenue, and fee totals.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            child: Column(
              children: [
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
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Generate report',
                  isLoading: controller.isSubmitting,
                  onPressed: () async {
                    final bool ok = await controller.loadReport(
                      start: _start,
                      end: _end,
                    );
                    if (!context.mounted) return;
                    if (!ok && controller.errorMessage != null) {
                      ToastService.show(
                        context,
                        controller.errorMessage!,
                        kind: ToastKind.error,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          if (report != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton(
                label: 'Export',
                variant: AppButtonVariant.secondary,
                expanded: false,
                onPressed: () => _export(report),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Metric(
                    label: 'Approved studios',
                    value: '${report.approvedStudios}',
                  ),
                  _Metric(
                    label: 'Active musicians',
                    value: '${report.activeMusicians}',
                  ),
                  _Metric(
                    label: 'Confirmed / completed bookings',
                    value: '${report.confirmedBookings}',
                  ),
                  _Metric(
                    label: 'Amount paid',
                    value: DateTimeUtils.formatMoney(report.amountPaid),
                    emphasize: true,
                  ),
                  _Metric(
                    label: 'Platform fee total',
                    value: DateTimeUtils.formatMoney(report.platformFeeTotal),
                    emphasize: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('By studio', style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            if (report.bookingsByStudio.isEmpty)
              Text(
                'No paid bookings in this range.',
                style: textTheme.bodySmall,
              )
            else
              ...report.bookingsByStudio.values.map(
                (StudioReportLine line) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: SectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(line.studioName, style: textTheme.titleSmall),
                        Text('${line.bookingCount} booking(s)'),
                        Text(
                          'Paid ${DateTimeUtils.formatMoney(line.amountPaid)} · Fee ${DateTimeUtils.formatMoney(line.platformFee)}',
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final TextStyle? style = emphasize
        ? Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AppColors.orangeHot)
        : Theme.of(context).textTheme.bodyLarge;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
