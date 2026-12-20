import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../controllers/musician/browse_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/date_time_utils.dart';
import '../../../core/widgets/section_card.dart';
import '../../../models/studio_model.dart';

class StudioResultTile extends StatelessWidget {
  const StudioResultTile({
    super.key,
    required this.result,
    required this.onTap,
    this.onFavorite,
  });

  final StudioSearchResult result;
  final VoidCallback onTap;
  final VoidCallback? onFavorite;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioModel studio = result.studio;
    final BandArColors colors = context.bandar;

    return SectionCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Hero(
            tag: 'studio-cover-${studio.id}',
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppSpacing.radiusMd),
              ),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: studio.coverImageUrl == null
                    ? ColoredBox(
                        color: colors.soft,
                        child: Center(
                          child: Text(
                            studio.name.isEmpty
                                ? 'S'
                                : studio.name.substring(0, 1).toUpperCase(),
                            style: textTheme.headlineMedium?.copyWith(
                              color: colors.muted,
                            ),
                          ),
                        ),
                      )
                    : CachedNetworkImage(
                        imageUrl: studio.coverImageUrl!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        memCacheWidth: 800,
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(studio.name, style: textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        studio.city,
                        style: textTheme.bodySmall,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${result.matchingRooms.length} room${result.matchingRooms.length == 1 ? '' : 's'}'
                        '${studio.reviewCount > 0 ? ' · ${studio.averageRating.toStringAsFixed(1)}★' : ''}'
                        '${result.distanceKm == null ? '' : ' · ${result.distanceKm!.toStringAsFixed(1)} km'}'
                        '${studio.isRequestToBook ? ' · Request to book' : ' · Instant book'}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (onFavorite != null)
                      IconButton(
                        tooltip: result.isFavorite
                            ? 'Remove favorite'
                            : 'Save favorite',
                        onPressed: onFavorite,
                        icon: Icon(
                          result.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: result.isFavorite
                              ? AppColors.orangeHot
                              : colors.muted,
                        ),
                      ),
                    Text(
                      '${DateTimeUtils.formatMoney(result.lowestRate)}+/hr',
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.orangeHot,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
