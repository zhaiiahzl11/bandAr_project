import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_ui.dart';

class AdminHairline extends StatelessWidget {
  const AdminHairline({super.key});

  @override
  Widget build(BuildContext context) => const AppHairline();
}

class AdminSectionLabel extends StatelessWidget {
  const AdminSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => AppSectionLabel(label);
}

class AdminEmptyNote extends StatelessWidget {
  const AdminEmptyNote(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => AppEmptyNote(message);
}

/// Shared module header so Home, Studio, and Bookings stay aligned.
class AdminModuleHeader extends StatelessWidget {
  const AdminModuleHeader({
    super.key,
    required this.title,
    required this.sections,
    required this.selectedIndex,
    required this.onSelect,
    this.actions = const <Widget>[],
  });

  final String title;
  final List<String> sections;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (actions.isNotEmpty) ...[
                const SizedBox(width: AppSpacing.sm),
                ...actions,
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppSectionTabs(
            sections: sections,
            selectedIndex: selectedIndex,
            onSelect: onSelect,
          ),
        ],
      ),
    );
  }
}

class AdminPageScaffold extends StatelessWidget {
  const AdminPageScaffold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bandar.canvas,
      body: ColoredBox(
        color: context.bandar.canvas,
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpacing.adminMaxWidth,
              ),
              child: SizedBox(
                width: double.infinity,
                height: double.infinity,
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum AdminStudioSection { profile, rooms, schedule, reviews }

AdminStudioSection adminStudioSectionFromQuery(String? value) {
  switch (value) {
    case 'rooms':
      return AdminStudioSection.rooms;
    case 'schedule':
      return AdminStudioSection.schedule;
    case 'reviews':
      return AdminStudioSection.reviews;
    case 'profile':
    default:
      return AdminStudioSection.profile;
  }
}
