import 'package:flutter/material.dart';

import '../design_system/feedback/dialog_service.dart';
import '../design_system/feedback/toast_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

export '../design_system/feedback/dialog_service.dart';
export '../design_system/feedback/toast_service.dart';

/// Short success and error feedback. Uses the floating snack bar as a toast.
void showAppToast(
  BuildContext context,
  String message, {
  ToastKind kind = ToastKind.info,
  VoidCallback? onUndo,
}) {
  ToastService.show(context, message, kind: kind, onUndo: onUndo);
}

/// Centered confirmation for short or destructive decisions.
Future<bool> showAppConfirmDialog({
  required BuildContext context,
  required String title,
  required String message,
  String cancelLabel = 'Cancel',
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) {
  if (destructive) {
    return DialogService.destructiveConfirm(
      context: context,
      title: title,
      message: message,
      cancelLabel: cancelLabel,
      confirmLabel: confirmLabel,
      holdToConfirm: true,
    );
  }
  return DialogService.confirm(
    context: context,
    title: title,
    message: message,
    cancelLabel: cancelLabel,
    confirmLabel: confirmLabel,
  );
}

/// Reason capture used before a destructive or rejecting action.
Future<String?> showAppReasonDialog({
  required BuildContext context,
  required String title,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  String fieldLabel = 'Reason',
  String? hint,
  bool destructive = true,
}) {
  return DialogService.reason(
    context: context,
    title: title,
    confirmLabel: confirmLabel,
    cancelLabel: cancelLabel,
    fieldLabel: fieldLabel,
    hint: hint,
    destructive: destructive,
  );
}

/// Side panel on wide layouts, sheet on compact layouts.
Future<T?> showAppSidePanel<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double width = AppSpacing.sidePanel,
}) {
  return DialogService.sidePanel<T>(
    context: context,
    builder: builder,
    width: width,
  );
}

/// Back control, left-aligned title, and optional trailing status or actions.
class AppBackHeader extends StatelessWidget {
  const AppBackHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.titleTrailing,
    this.actions = const <Widget>[],
  });

  final String title;
  final VoidCallback onBack;
  final Widget? titleTrailing;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              tooltip: 'Back',
              onPressed: onBack,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(
                width: AppSpacing.touchTarget,
                height: AppSpacing.touchTarget,
              ),
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.arrow_back_rounded),
              color: context.bandar.ink,
            ),
            const Spacer(),
            ...actions,
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: <Widget>[
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            ?titleTrailing,
          ],
        ),
      ],
    );
  }
}

/// Label on the left, value aligned to the right.
class AppKeyValue extends StatelessWidget {
  const AppKeyValue({
    super.key,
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
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: context.bandar.muted),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}

/// Right-aligned action cluster for form and page footers.
class AppActionBar extends StatelessWidget {
  const AppActionBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: children,
      ),
    );
  }
}

/// Shared section label used by musician and admin screens.
class AppSectionLabel extends StatelessWidget {
  const AppSectionLabel(this.label, {super.key, this.action});

  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: context.bandar.muted,
                letterSpacing: 0.4,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class AppHairline extends StatelessWidget {
  const AppHairline({super.key});

  @override
  Widget build(BuildContext context) {
    return Divider(
      height: AppSpacing.hairline,
      thickness: AppSpacing.hairline,
      color: context.bandar.border,
    );
  }
}

class AppEmptyNote extends StatelessWidget {
  const AppEmptyNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: context.bandar.muted),
      ),
    );
  }
}

/// Compact metric used on analytics and report summaries.
class AppMetric extends StatelessWidget {
  const AppMetric({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.bodySmall),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            value,
            style: textTheme.headlineSmall?.copyWith(
              color: emphasize ? AppColors.orangeHot : context.bandar.ink,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Label/value row for detail screens.
class AppInfoRow extends StatelessWidget {
  const AppInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.onTap,
    this.trailing,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodySmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(value.isEmpty ? '—' : value, style: textTheme.titleSmall),
              ],
            ),
          ),
          ?trailing,
          if (onTap != null)
            Icon(
              Icons.chevron_right_rounded,
              color: context.bandar.muted,
              size: AppSpacing.iconMd,
            ),
        ],
      ),
    );

    if (onTap == null) return row;
    return InkWell(onTap: onTap, child: row);
  }
}

class AppNavRow extends StatelessWidget {
  const AppNavRow({
    super.key,
    required this.label,
    this.icon,
    this.value,
    this.onTap,
    this.destructive = false,
    this.selected = false,
    this.showChevron = true,
  });

  final String label;
  final IconData? icon;
  final String? value;
  final VoidCallback? onTap;
  final bool destructive;
  final bool selected;
  final bool showChevron;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color color = destructive ? AppColors.danger : context.bandar.ink;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: AppSpacing.iconMd, color: color),
              const SizedBox(width: AppSpacing.md),
            ],
            Expanded(
              child: Text(
                label,
                style: textTheme.titleSmall?.copyWith(color: color),
              ),
            ),
            if (value != null) Text(value!, style: textTheme.bodySmall),
            if (selected)
              const Icon(
                Icons.check_rounded,
                color: AppColors.orange,
                size: AppSpacing.iconMd,
              )
            else if (showChevron && onTap != null && !destructive)
              Icon(
                Icons.chevron_right_rounded,
                color: context.bandar.muted,
                size: AppSpacing.iconMd,
              ),
          ],
        ),
      ),
    );
  }
}

/// Horizontal section switcher with an underline indicator.
class AppSectionTabs extends StatelessWidget {
  const AppSectionTabs({
    super.key,
    required this.sections,
    required this.selectedIndex,
    required this.onSelect,
  });

  final List<String> sections;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < sections.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.md),
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(AppSpacing.radiusXs),
                child: Padding(
                  padding: const EdgeInsets.only(
                    top: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sections[i],
                        style: textTheme.titleSmall?.copyWith(
                          color: selectedIndex == i
                              ? context.bandar.ink
                              : context.bandar.muted,
                          fontWeight: selectedIndex == i
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AnimatedContainer(
                        duration: AppMotion.fast,
                        height: AppSpacing.indicator,
                        width: selectedIndex == i ? AppSpacing.iconMd : 0,
                        color: AppColors.orange,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class AppPageTitle extends StatelessWidget {
  const AppPageTitle({
    super.key,
    required this.title,
    this.actions = const <Widget>[],
  });

  final String title;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...actions,
      ],
    );
  }
}
