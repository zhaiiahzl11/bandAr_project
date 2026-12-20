import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/paged_separated_list.dart';
import '../../models/audit_log_model.dart';
import '../../models/dispute_model.dart';
import '../../models/review_model.dart';
import '../../models/review_report_model.dart';
import '../../models/user_model.dart';
import '../shell/app_page_scaffold.dart';

class SuperAdminModerationView extends StatefulWidget {
  const SuperAdminModerationView({super.key});

  @override
  State<SuperAdminModerationView> createState() =>
      _SuperAdminModerationViewState();
}

class _SuperAdminModerationViewState extends State<SuperAdminModerationView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final UserModel? actor = context.watch<AuthController>().currentUser;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return AppPageScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageGutter,
              AppSpacing.lg,
              AppSpacing.pageGutter,
              AppSpacing.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Moderation', style: textTheme.headlineSmall),
                Text(
                  'Disputes, reported reviews, and the audit log.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  children: [
                    AppChip(
                      label: 'Disputes',
                      selected: _tab == 0,
                      onTap: () => setState(() => _tab = 0),
                    ),
                    AppChip(
                      label: 'Reviews',
                      selected: _tab == 1,
                      onTap: () => setState(() => _tab = 1),
                    ),
                    AppChip(
                      label: 'Audit log',
                      selected: _tab == 2,
                      onTap: () => setState(() => _tab = 2),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: controller.isLoading
                ? const SkeletonList()
                : RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: switch (_tab) {
                      1 => _ReviewsTab(actor: actor),
                      2 => const _AuditTab(),
                      _ => _DisputesTab(actor: actor),
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DisputesTab extends StatelessWidget {
  const _DisputesTab({required this.actor});

  final UserModel? actor;

  @override
  Widget build(BuildContext context) {
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final List<DisputeModel> items = controller.disputes;
    if (items.isEmpty) {
      return const CustomScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverFillRemaining(
            child: EmptyState(
              title: 'No disputes',
              message: 'Booking disputes from musicians and studios show here.',
            ),
          ),
        ],
      );
    }
    return PagedSeparatedList(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.pageGutter),
      itemCount: items.length,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (BuildContext context, int index) {
        final DisputeModel dispute = items[index];
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      dispute.studioName.isEmpty
                          ? dispute.bookingId
                          : dispute.studioName,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  StatusChip(status: dispute.status),
                ],
              ),
              Text('Booking ${dispute.bookingId}'),
              Text(dispute.reason),
              if (dispute.resolution.isNotEmpty)
                Text(
                  'Resolution: ${dispute.resolution}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (dispute.isOpen && actor != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Resolve',
                        onPressed: () => _close(
                          context,
                          actor: actor!,
                          dispute: dispute,
                          status: DisputeStatus.resolved,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Dismiss',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => _close(
                          context,
                          actor: actor!,
                          dispute: dispute,
                          status: DisputeStatus.dismissed,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _close(
    BuildContext context, {
    required UserModel actor,
    required DisputeModel dispute,
    required String status,
  }) async {
    final String? resolution = await DialogService.reason(
      context: context,
      title: status == DisputeStatus.resolved
          ? 'Resolve dispute'
          : 'Dismiss dispute',
      confirmLabel: status == DisputeStatus.resolved ? 'Resolve' : 'Dismiss',
      hint: 'Note for the audit log',
    );
    if (resolution == null || !context.mounted) return;
    final SuperAdminController controller = context
        .read<SuperAdminController>();
    final bool ok = await controller.resolveDispute(
      actor: actor,
      dispute: dispute,
      status: status,
      resolution: resolution,
    );
    if (!context.mounted) return;
    final String? message = ok
        ? controller.infoMessage
        : controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
  }
}

class _ReviewsTab extends StatelessWidget {
  const _ReviewsTab({required this.actor});

  final UserModel? actor;

  @override
  Widget build(BuildContext context) {
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final List<ReviewReportModel> items = controller.reviewReports;
    if (items.isEmpty) {
      return const CustomScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverFillRemaining(
            child: EmptyState(
              title: 'No reported reviews',
              message: 'Reports from musicians and studios show here.',
            ),
          ),
        ],
      );
    }
    return PagedSeparatedList(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.pageGutter),
      itemCount: items.length,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (BuildContext context, int index) {
        final ReviewReportModel report = items[index];
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Review ${report.reviewId}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  StatusChip(status: report.status),
                ],
              ),
              Text(report.reason),
              if (report.isOpen && actor != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppButton(
                      label: 'Hide review',
                      variant: AppButtonVariant.destructive,
                      expanded: false,
                      onPressed: () => _moderate(
                        context,
                        actor: actor!,
                        report: report,
                        action: 'hide',
                      ),
                    ),
                    AppButton(
                      label: 'Dismiss report',
                      variant: AppButtonVariant.secondary,
                      expanded: false,
                      onPressed: () => _moderate(
                        context,
                        actor: actor!,
                        report: report,
                        action: 'dismiss',
                      ),
                    ),
                    AppButton(
                      label: 'Restore',
                      expanded: false,
                      onPressed: () => _moderate(
                        context,
                        actor: actor!,
                        report: report,
                        action: 'restore',
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _moderate(
    BuildContext context, {
    required UserModel actor,
    required ReviewReportModel report,
    required String action,
  }) async {
    final SuperAdminController controller = context
        .read<SuperAdminController>();
    final ReviewModel? review = await controller.reviewForReport(report);
    if (!context.mounted) return;
    if (review == null) {
      ToastService.show(context, 'Review was not found.');
      return;
    }
    final bool ok = await controller.moderateReview(
      actor: actor,
      review: review,
      action: action,
    );
    if (!context.mounted) return;
    final String? message = ok
        ? controller.infoMessage
        : controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
  }
}

class _AuditTab extends StatelessWidget {
  const _AuditTab();

  @override
  Widget build(BuildContext context) {
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final List<AuditLogModel> items = controller.auditLogs;
    if (items.isEmpty) {
      return const CustomScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        slivers: <Widget>[
          SliverFillRemaining(
            child: EmptyState(
              title: 'No audit entries',
              message: 'Privileged actions will appear here.',
            ),
          ),
        ],
      );
    }
    return PagedSeparatedList(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.pageGutter),
      itemCount: items.length,
      separatorBuilder: (BuildContext context, int index) =>
          const SizedBox(height: AppSpacing.sm),
      itemBuilder: (BuildContext context, int index) {
        final AuditLogModel log = items[index];
        return SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(log.type, style: Theme.of(context).textTheme.titleSmall),
              if (log.createdAt != null)
                Text(DateTimeUtils.formatDateTime(log.createdAt!)),
              if (log.actorUid != null) Text('Actor: ${log.actorUid}'),
              if (log.targetUid != null) Text('User: ${log.targetUid}'),
              if (log.studioId != null) Text('Studio: ${log.studioId}'),
              if (log.bookingId != null) Text('Booking: ${log.bookingId}'),
              if (log.status != null) Text('Status: ${log.status}'),
              if ((log.reason ?? '').isNotEmpty) Text(log.reason!),
            ],
          ),
        );
      },
    );
  }
}
