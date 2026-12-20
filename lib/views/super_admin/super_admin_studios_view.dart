import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/design_system/design_system.dart';
import '../../core/widgets/paged_separated_list.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../shell/app_page_scaffold.dart';

class SuperAdminStudiosView extends StatelessWidget {
  const SuperAdminStudiosView({super.key});

  @override
  Widget build(BuildContext context) {
    final AuthController auth = context.watch<AuthController>();
    final SuperAdminController controller = context
        .watch<SuperAdminController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final UserModel? actor = auth.currentUser;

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
                Text('Studio verification', style: textTheme.headlineSmall),
                Text(
                  'Review pending studios first, then approve, reject, suspend, or reactivate.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'All',
                        selected: controller.studioFilter == 'all',
                        onTap: () => controller.setStudioFilter('all'),
                      ),
                      _FilterChip(
                        label: 'Pending',
                        selected:
                            controller.studioFilter == StudioStatus.pending,
                        onTap: () =>
                            controller.setStudioFilter(StudioStatus.pending),
                      ),
                      _FilterChip(
                        label: 'Approved',
                        selected:
                            controller.studioFilter == StudioStatus.approved,
                        onTap: () =>
                            controller.setStudioFilter(StudioStatus.approved),
                      ),
                      _FilterChip(
                        label: 'Rejected',
                        selected:
                            controller.studioFilter == StudioStatus.rejected,
                        onTap: () =>
                            controller.setStudioFilter(StudioStatus.rejected),
                      ),
                      _FilterChip(
                        label: 'Suspended',
                        selected:
                            controller.studioFilter == StudioStatus.suspended,
                        onTap: () =>
                            controller.setStudioFilter(StudioStatus.suspended),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: controller.isLoading
                ? const SkeletonList()
                : controller.filteredStudios.isEmpty
                ? RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: const CustomScrollView(
                      physics: AlwaysScrollableScrollPhysics(),
                      slivers: <Widget>[
                        SliverFillRemaining(
                          child: EmptyState(
                            title: 'No studios',
                            message: 'Nothing matches this filter yet.',
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: PagedSeparatedList(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(AppSpacing.pageGutter),
                      itemCount: controller.filteredStudios.length,
                      separatorBuilder: (BuildContext _, int index) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (BuildContext context, int index) {
                        final StudioModel studio =
                            controller.filteredStudios[index];
                        return SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      studio.name,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  StatusChip(status: studio.status),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text('${studio.city} · ${studio.address}'),
                              Text('Contact: ${studio.contactNumber}'),
                              Text(
                                'Owner: ${studio.ownerId}',
                                style: textTheme.bodySmall,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Wrap(
                                spacing: AppSpacing.sm,
                                runSpacing: AppSpacing.sm,
                                children: [
                                  if (studio.status ==
                                      StudioStatus.pending) ...[
                                    AppButton(
                                      label: 'Approve',
                                      expanded: false,
                                      onPressed: actor == null
                                          ? null
                                          : () => _run(
                                              context,
                                              controller.approveStudio(
                                                actor: actor,
                                                studio: studio,
                                              ),
                                            ),
                                    ),
                                    AppButton(
                                      label: 'Reject',
                                      variant: AppButtonVariant.destructive,
                                      expanded: false,
                                      onPressed: actor == null
                                          ? null
                                          : () => _promptReason(
                                              context,
                                              title: 'Reject studio',
                                              onConfirm: (String reason) =>
                                                  _run(
                                                    context,
                                                    controller.rejectStudio(
                                                      actor: actor,
                                                      studio: studio,
                                                      reason: reason,
                                                    ),
                                                  ),
                                            ),
                                    ),
                                  ],
                                  if (studio.status == StudioStatus.approved)
                                    AppButton(
                                      label: 'Suspend',
                                      variant: AppButtonVariant.secondary,
                                      expanded: false,
                                      onPressed: actor == null
                                          ? null
                                          : () => _promptReason(
                                              context,
                                              title: 'Suspend studio',
                                              onConfirm: (String reason) =>
                                                  _run(
                                                    context,
                                                    controller.suspendStudio(
                                                      actor: actor,
                                                      studio: studio,
                                                      reason: reason,
                                                    ),
                                                  ),
                                            ),
                                    ),
                                  if (studio.status == StudioStatus.suspended ||
                                      studio.status == StudioStatus.rejected)
                                    AppButton(
                                      label: 'Reactivate',
                                      expanded: false,
                                      onPressed: actor == null
                                          ? null
                                          : () => _run(
                                              context,
                                              controller.reactivateStudio(
                                                actor: actor,
                                                studio: studio,
                                              ),
                                            ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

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

  Future<void> _promptReason(
    BuildContext context, {
    required String title,
    required Future<void> Function(String reason) onConfirm,
  }) async {
    final String? reason = await DialogService.reason(
      context: context,
      title: title,
      confirmLabel: 'Confirm',
      hint: 'Explain the decision for the studio owner',
    );
    if (reason == null || reason.isEmpty) return;
    await onConfirm(reason);
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: AppChip(label: label, selected: selected, onTap: onTap),
    );
  }
}
