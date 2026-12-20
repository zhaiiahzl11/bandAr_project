import 'package:flutter/material.dart';

import '../../../core/widgets/app_ui.dart';

class MusicianSectionLabel extends StatelessWidget {
  const MusicianSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => AppSectionLabel(label);
}

class MusicianInfoRow extends StatelessWidget {
  const MusicianInfoRow({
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
    return AppInfoRow(
      label: label,
      value: value,
      onTap: onTap,
      trailing: trailing,
    );
  }
}

class MusicianNavRow extends StatelessWidget {
  const MusicianNavRow({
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
    return AppNavRow(
      label: label,
      icon: icon,
      value: value,
      onTap: onTap,
      destructive: destructive,
      selected: selected,
      showChevron: showChevron,
    );
  }
}

class MusicianHairline extends StatelessWidget {
  const MusicianHairline({super.key});

  @override
  Widget build(BuildContext context) => const AppHairline();
}
