import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_bottom_nav.dart';

class AppShellDestination {
  const AppShellDestination({
    required this.label,
    required this.icon,
    IconData? selectedIcon,
  }) : selectedIcon = selectedIcon ?? icon;

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Shared role shell. Musician stays on bottom nav. Admin and Super Admin
/// switch to a rail on tablet and desktop widths.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.navigationShell,
    required this.destinations,
    required this.roleLabel,
    this.useRail = false,
  });

  final StatefulNavigationShell navigationShell;
  final List<AppShellDestination> destinations;
  final String roleLabel;
  final bool useRail;

  void _select(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final bool rail = useRail && width >= AppSpacing.compactBreakpoint;
    final bool wide = width >= AppSpacing.wideBreakpoint;
    final int index = navigationShell.currentIndex;
    final BandArColors colors = context.bandar;

    if (rail) {
      return Scaffold(
        backgroundColor: colors.canvas,
        body: Row(
          children: <Widget>[
            SizedBox(
              width: wide ? AppSpacing.navRailWide : AppSpacing.navRailCompact,
              child: ColoredBox(
                color: colors.elevated,
                child: SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      wide ? AppSpacing.md : AppSpacing.sm,
                      AppSpacing.lg,
                      wide ? AppSpacing.md : AppSpacing.sm,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            wide ? AppSpacing.sm : 0,
                            0,
                            wide ? AppSpacing.sm : 0,
                            AppSpacing.lg,
                          ),
                          child: wide
                              ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      'BandAr',
                                      style: AppTypography.brandMark(
                                        fontSize: AppTypography.brandShell,
                                        color: colors.ink,
                                      ),
                                    ),
                                    const SizedBox(height: AppSpacing.xxs),
                                    Text(
                                      roleLabel,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                )
                              : Center(
                                  child: Text(
                                    'B',
                                    style: AppTypography.brandMark(
                                      fontSize: AppTypography.brandShell,
                                      color: colors.ink,
                                    ),
                                  ),
                                ),
                        ),
                        for (int i = 0; i < destinations.length; i++)
                          _RailItem(
                            destination: destinations[i],
                            selected: index == i,
                            compact: !wide,
                            onTap: () => _select(i),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            VerticalDivider(width: AppSpacing.hairline, color: colors.border),
            Expanded(child: navigationShell),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: colors.canvas,
      body: navigationShell,
      bottomNavigationBar: AppBottomNav(
        selectedIndex: index,
        onSelect: _select,
        destinations: <AppBottomNavDestination>[
          for (final AppShellDestination destination in destinations)
            AppBottomNavDestination(
              icon: destination.icon,
              selectedIcon: destination.selectedIcon,
              label: destination.label,
            ),
        ],
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.destination,
    required this.selected,
    required this.onTap,
    required this.compact,
  });

  final AppShellDestination destination;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    final Color color = selected ? AppColors.orangeDeep : colors.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: Material(
          color: selected ? colors.accentSoft : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 0 : AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: compact
                  ? Column(
                      children: <Widget>[
                        Icon(
                          selected
                              ? destination.selectedIcon
                              : destination.icon,
                          size: AppSpacing.iconMd,
                          color: selected ? AppColors.orange : colors.muted,
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          destination.label,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: color),
                        ),
                      ],
                    )
                  : Row(
                      children: <Widget>[
                        Icon(
                          selected
                              ? destination.selectedIcon
                              : destination.icon,
                          size: AppSpacing.iconMd,
                          color: selected ? AppColors.orange : colors.muted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          destination.label,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: color,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
