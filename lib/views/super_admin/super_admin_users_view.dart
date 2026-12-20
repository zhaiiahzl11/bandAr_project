import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/super_admin/super_admin_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/account_impact.dart';
import '../../core/widgets/paged_separated_list.dart';
import '../../models/user_model.dart';
import '../shell/app_page_scaffold.dart';

class SuperAdminUsersView extends StatefulWidget {
  const SuperAdminUsersView({super.key});

  @override
  State<SuperAdminUsersView> createState() => _SuperAdminUsersViewState();
}

class _SuperAdminUsersViewState extends State<SuperAdminUsersView> {
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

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
                Text('User management', style: textTheme.headlineSmall),
                Text(
                  'Provision owners and Super Admins. Suspend, ban, or reactivate accounts.',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                AppSearchBar(
                  controller: _searchCtrl,
                  hint: 'Name, email, or mobile',
                  onChanged: controller.setUserSearch,
                  onSubmitted: controller.setUserSearch,
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'All roles',
                        selected: controller.userRoleFilter == 'all',
                        onTap: () => controller.setUserRoleFilter('all'),
                      ),
                      _FilterChip(
                        label: 'Musicians',
                        selected:
                            controller.userRoleFilter == UserRoles.musician,
                        onTap: () =>
                            controller.setUserRoleFilter(UserRoles.musician),
                      ),
                      _FilterChip(
                        label: 'Owners',
                        selected: controller.userRoleFilter == UserRoles.admin,
                        onTap: () =>
                            controller.setUserRoleFilter(UserRoles.admin),
                      ),
                      _FilterChip(
                        label: 'Super Admins',
                        selected:
                            controller.userRoleFilter == UserRoles.superAdmin,
                        onTap: () =>
                            controller.setUserRoleFilter(UserRoles.superAdmin),
                      ),
                      _FilterChip(
                        label: 'Active',
                        selected:
                            controller.userStatusFilter == AccountStatus.active,
                        onTap: () => controller.setUserStatusFilter(
                          AccountStatus.active,
                        ),
                      ),
                      _FilterChip(
                        label: 'Suspended',
                        selected:
                            controller.userStatusFilter ==
                            AccountStatus.suspended,
                        onTap: () => controller.setUserStatusFilter(
                          AccountStatus.suspended,
                        ),
                      ),
                      _FilterChip(
                        label: 'Banned',
                        selected:
                            controller.userStatusFilter == AccountStatus.banned,
                        onTap: () => controller.setUserStatusFilter(
                          AccountStatus.banned,
                        ),
                      ),
                      if (controller.userStatusFilter != 'all')
                        _FilterChip(
                          label: 'Any status',
                          selected: false,
                          onTap: () => controller.setUserStatusFilter('all'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                AppButton(
                  label: 'Provision account',
                  icon: Icons.person_add_alt_1_rounded,
                  onPressed: actor == null
                      ? null
                      : () => _openProvisionSheet(context, actor: actor),
                ),
              ],
            ),
          ),
          Expanded(
            child: controller.isLoading
                ? const SkeletonList()
                : controller.filteredUsers.isEmpty
                ? RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: const CustomScrollView(
                      physics: AlwaysScrollableScrollPhysics(),
                      slivers: <Widget>[
                        SliverFillRemaining(
                          child: EmptyState(
                            title: 'No users found',
                            message:
                                'Adjust filters or provision a new account.',
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: controller.refresh,
                    child: PagedSeparatedList(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageGutter,
                        AppSpacing.sm,
                        AppSpacing.pageGutter,
                        AppSpacing.xl,
                      ),
                      itemCount: controller.filteredUsers.length,
                      separatorBuilder: (BuildContext _, int index) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (BuildContext context, int index) {
                        final UserModel user = controller.filteredUsers[index];
                        final bool isSelf = actor?.uid == user.uid;
                        return SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      user.name,
                                      style: textTheme.titleMedium,
                                    ),
                                  ),
                                  StatusChip(status: user.status),
                                ],
                              ),
                              Text(user.email),
                              Text(user.mobileNumber),
                              Text(
                                _roleLabel(user.role),
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.orangeHot,
                                ),
                              ),
                              if (!isSelf) ...[
                                const SizedBox(height: AppSpacing.md),
                                if (user.status == AccountStatus.active)
                                  Row(
                                    children: [
                                      Expanded(
                                        child: AppButton(
                                          label: 'Suspend',
                                          variant: AppButtonVariant.secondary,
                                          onPressed: actor == null
                                              ? null
                                              : () => _promptStatusChange(
                                                  context,
                                                  actor: actor,
                                                  user: user,
                                                  ban: false,
                                                ),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: AppButton(
                                          label: 'Ban',
                                          variant: AppButtonVariant.destructive,
                                          onPressed: actor == null
                                              ? null
                                              : () => _promptStatusChange(
                                                  context,
                                                  actor: actor,
                                                  user: user,
                                                  ban: true,
                                                ),
                                        ),
                                      ),
                                    ],
                                  )
                                else
                                  AppButton(
                                    label: 'Reactivate',
                                    onPressed: actor == null
                                        ? null
                                        : () => _run(
                                            context,
                                            controller.reactivateUser(
                                              actor: actor,
                                              user: user,
                                            ),
                                          ),
                                  ),
                              ],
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

  String _roleLabel(String role) {
    switch (role) {
      case UserRoles.admin:
        return 'Studio owner';
      case UserRoles.superAdmin:
        return 'Super Admin';
      case UserRoles.musician:
      default:
        return 'Musician';
    }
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

  Future<void> _promptStatusChange(
    BuildContext context, {
    required UserModel actor,
    required UserModel user,
    required bool ban,
  }) async {
    final SuperAdminController controller = context
        .read<SuperAdminController>();
    final String impact = AccountImpact.preview(
      user: user,
      bookings: controller.bookings,
      studios: controller.studios,
      action: ban ? 'ban' : 'suspend',
    );
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: '${ban ? 'Ban' : 'Suspend'} ${user.name}',
      message: ban
          ? 'This account will lose access immediately.'
          : 'This account will be blocked from signing in.',
      confirmLabel: ban ? 'Ban' : 'Suspend',
      impact: impact,
      typeToConfirm: ban ? 'BAN' : null,
    );
    if (!confirmed || !context.mounted) return;
    final String? reason = await DialogService.reason(
      context: context,
      title: '${ban ? 'Ban' : 'Suspend'} ${user.name}',
      confirmLabel: ban ? 'Ban' : 'Suspend',
      hint: 'Required for audit trail',
    );
    if (reason == null || reason.isEmpty || !context.mounted) return;
    await _run(
      context,
      ban
          ? controller.banUser(actor: actor, user: user, reason: reason)
          : controller.suspendUser(actor: actor, user: user, reason: reason),
    );
  }

  Future<void> _openProvisionSheet(
    BuildContext context, {
    required UserModel actor,
  }) async {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController emailCtrl = TextEditingController();
    final TextEditingController mobileCtrl = TextEditingController();
    final TextEditingController passwordCtrl = TextEditingController();
    final SuperAdminController controller = context
        .read<SuperAdminController>();
    String role = UserRoles.admin;
    bool obscure = true;

    try {
      await DialogService.formSheet<void>(
        context: context,
        title: 'Provision privileged account',
        builder: (BuildContext sheetContext) {
          return StatefulBuilder(
            builder: (BuildContext modalContext, StateSetter setModalState) {
              return Form(
                key: formKey,
                child: ListView(
                  children: [
                    Text(
                      'Creates Auth credentials and a Firestore profile through a secure backend call.',
                      style: Theme.of(modalContext).textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Role',
                      style: Theme.of(modalContext).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment<String>(
                          value: UserRoles.admin,
                          label: Text('Studio owner'),
                          icon: Icon(Icons.apartment_outlined),
                        ),
                        ButtonSegment<String>(
                          value: UserRoles.superAdmin,
                          label: Text('Super Admin'),
                          icon: Icon(Icons.shield_outlined),
                        ),
                      ],
                      selected: <String>{role},
                      onSelectionChanged: (Set<String> selected) {
                        if (selected.isEmpty) return;
                        setModalState(() => role = selected.first);
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: nameCtrl,
                      label: 'Full name',
                      prefixIcon: Icons.person_outline,
                      validator: (String? value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Name is required'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: emailCtrl,
                      label: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      prefixIcon: Icons.email_outlined,
                      validator: (String? value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email is required';
                        }
                        if (!value.contains('@')) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: mobileCtrl,
                      label: 'Mobile number',
                      keyboardType: TextInputType.phone,
                      prefixIcon: Icons.phone_outlined,
                      validator: (String? value) =>
                          (value == null || value.trim().isEmpty)
                          ? 'Mobile number is required'
                          : null,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: passwordCtrl,
                      label: 'Temporary password',
                      obscureText: obscure,
                      prefixIcon: Icons.lock_outline,
                      onToggleObscure: () =>
                          setModalState(() => obscure = !obscure),
                      validator: (String? value) {
                        if (value == null ||
                            value.length < AppConstants.minPasswordLength) {
                          return 'At least ${AppConstants.minPasswordLength} characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppButton(
                      label: 'Create account',
                      isLoading: controller.isSubmitting,
                      onPressed: controller.isSubmitting
                          ? null
                          : () async {
                              if (!(formKey.currentState?.validate() ??
                                  false)) {
                                return;
                              }
                              setModalState(() {});
                              final bool ok = await controller.provisionAccount(
                                actor: actor,
                                name: nameCtrl.text,
                                email: emailCtrl.text,
                                mobileNumber: mobileCtrl.text,
                                temporaryPassword: passwordCtrl.text,
                                role: role,
                              );
                              if (!sheetContext.mounted) return;
                              setModalState(() {});
                              if (ok) {
                                final String message =
                                    controller.infoMessage ??
                                    'Account provisioned.';
                                Navigator.of(sheetContext).pop();
                                if (context.mounted) {
                                  ToastService.show(
                                    context,
                                    message,
                                    kind: ToastKind.success,
                                  );
                                }
                              } else if (controller.errorMessage != null) {
                                ToastService.show(
                                  sheetContext,
                                  controller.errorMessage!,
                                  kind: ToastKind.error,
                                );
                              }
                            },
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } finally {
      await Future<void>.delayed(Duration.zero);
      nameCtrl.dispose();
      emailCtrl.dispose();
      mobileCtrl.dispose();
      passwordCtrl.dispose();
    }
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
