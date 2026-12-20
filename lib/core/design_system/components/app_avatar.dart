import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../tokens/app_colors.dart';
import '../tokens/app_spacing.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    super.key,
    this.imageUrl,
    this.name,
    this.size = AppSpacing.logoAuth,
  });

  final String? imageUrl;
  final String? name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final String initials = _initials(name);
    final Widget fallback = ColoredBox(
      color: context.bandar.accentSoft,
      child: Center(
        child: Text(
          initials,
          style: Theme.of(context).textTheme.titleSmall
              ?.copyWith(color: AppColors.orangeDeep),
        ),
      ),
    );

    return Semantics(
      label: name == null || name!.trim().isEmpty ? 'Avatar' : name,
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: imageUrl == null || imageUrl!.trim().isEmpty
              ? fallback
              : CachedNetworkImage(
                  imageUrl: imageUrl!,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => fallback,
                  errorWidget: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }

  static String _initials(String? name) {
    final String trimmed = name?.trim() ?? '';
    if (trimmed.isEmpty) return 'B';
    final List<String> parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
