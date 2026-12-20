import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/audit_log_model.dart';
import '../../models/platform_report_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../notifications/notification_bell.dart';
import '../shell/app_page_scaffold.dart';

class SuperAdminDashboardView extends StatelessWidget {
  const SuperAdminDashboardView({super.key});

  Future<void> _run(BuildContext context, Future<bool> action) async {
    final SuperAdminController controller = context
        .read<SuperAdminController>();
    final bool ok = await action;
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

  Future<void> _approve(
    BuildContext context,
    UserModel actor,
    StudioModel studio,
  ) {
    return _run(
      context,
      context.read<SuperAdminController>().approveStudio(
        actor: actor,
        studio: studio,
      ),
    );
  }

  Future<void> _reject(
    BuildContext context,
    UserModel actor,
    StudioModel studio,
  ) async {
    final String? reason = await DialogService.reason(
      context: context,
      title: 'Reject ${studio.name}',
      confirmLabel: 'Reject',
      hint: 'Explain the decision for the studio owner',
    );
    if (reason == null || !context.mounted) return;
    await _run(
      context,
      context.read<SuperAdminController>().rejectStudio(
        actor: actor,
        studio: studio,
        reason: reason,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final PlatformDashboardStats stats = controller.dashboardStats;
    final UserModel? actor = auth.currentUser;

    return AppPageScaffold(
      child: RefreshIndicator(
        onRefresh: controller.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pageGutter,
            AppSpacing.lg,
            AppSpacing.pageGutter,
            AppSpacing.xl,
          ),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Platform overview', style: textTheme.headlineSmall),
                      Text(
                        'Welcome, ${auth.currentUser?.name ?? 'Super Admin'}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                const NotificationBell(),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (controller.isLoading)
              const LoadingSkeleton(lines: 5)
            else ...[
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  _StatTile(
                    label: 'Pending studios',
                    value: '${stats.pendingStudios}',
                  ),
                  _StatTile(
                    label: 'Approved studios',
                    value: '${stats.approvedStudios}',
                  ),
                  _StatTile(
                    label: 'Open disputes',
                    value: '${stats.openDisputes}',
                  ),
                  _StatTile(
                    label: 'Reported reviews',
                    value: '${stats.openReviewReports}',
                  ),
                  _StatTile(
                    label: 'Active musicians',
                    value: '${stats.activeMusicians}',
                  ),
                  _StatTile(
                    label: 'Active owners',
                    value: '${stats.activeOwners}',
                  ),
                  _StatTile(
                    label: 'Paid bookings',
                    value: '${stats.confirmedBookings}',
                  ),
                  _StatTile(
                    label: 'Verified revenue',
                    value: DateTimeUtils.formatMoney(stats.verifiedRevenue),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              const AppSectionLabel('Quick actions'),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  AppButton(
                    label: 'Studios',
                    expanded: false,
                    onPressed: () => context.go(AppRoutes.superAdminStudios),
                  ),
                  AppButton(
                    label: 'Users',
                    variant: AppButtonVariant.secondary,
                    expanded: false,
                    onPressed: () => context.go(AppRoutes.superAdminUsers),
                  ),
                  AppButton(
                    label: 'Moderation',
                    variant: AppButtonVariant.secondary,
                    expanded: false,
                    onPressed: () => context.go(AppRoutes.superAdminModeration),
                  ),
                  AppButton(
                    label: 'Settings',
                    variant: AppButtonVariant.secondary,
                    expanded: false,
                    onPressed: () => context.go(AppRoutes.superAdminSettings),
                  ),
                  AppButton(
                    label: 'Platform reports',
                    variant: AppButtonVariant.secondary,
                    expanded: false,
                    onPressed: () => context.push(AppRoutes.superAdminReports),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Verification queue', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              if (controller.pendingStudios.isEmpty)
                Text(
                  'No studios waiting for review.',
                  style: textTheme.bodySmall,
                )
              else
                ...controller.pendingStudios.take(5).map((StudioModel studio) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  studio.name,
                                  style: textTheme.titleSmall,
                                ),
                              ),
                              StatusChip(status: studio.status),
                            ],
                          ),
                          Text('${studio.city} · ${studio.address}'),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: AppButton(
                                  label: 'Approve',
                                  onPressed: actor == null
                                      ? null
                                      : () => _approve(context, actor, studio),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: AppButton(
                                  label: 'Reject',
                                  variant: AppButtonVariant.destructive,
                                  onPressed: actor == null
                                      ? null
                                      : () => _reject(context, actor, studio),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: Text('Recent audit', style: textTheme.titleMedium),
                  ),
                  AppButton(
                    label: 'Open log',
                    variant: AppButtonVariant.text,
                    expanded: false,
                    onPressed: () => context.go(AppRoutes.superAdminModeration),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (controller.auditLogs.isEmpty)
                Text(
                  'Privileged actions will appear here.',
                  style: textTheme.bodySmall,
                )
              else
                ...controller.auditLogs.take(5).map((AuditLogModel log) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(log.type, style: textTheme.titleSmall),
                          if (log.createdAt != null)
                            Text(DateTimeUtils.formatDateTime(log.createdAt!)),
                          if ((log.reason ?? '').isNotEmpty) Text(log.reason!),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSpacing.statTile,
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(color: AppColors.orangeHot),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
