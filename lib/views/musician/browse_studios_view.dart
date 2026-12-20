import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/browse_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/l10n/app_copy.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/widgets/bandar_logo.dart';
import '../../core/widgets/paged_separated_list.dart';
import '../../models/recently_viewed_studio.dart';
import '../shell/app_page_scaffold.dart';
import '../notifications/notification_bell.dart';
import 'widgets/studio_map_panel.dart';
import 'widgets/studio_result_tile.dart';

class BrowseStudiosView extends StatefulWidget {
  const BrowseStudiosView({super.key, this.isHome = false});

  /// When true, this view is the musician home and shows brand + account actions.
  final bool isHome;

  @override
  State<BrowseStudiosView> createState() => _BrowseStudiosViewState();
}

class _BrowseStudiosViewState extends State<BrowseStudiosView> {
  late final BrowseController _controller;
  final TextEditingController _queryController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = BrowseController();
    final String? uid = context.read<AuthController>().currentUser?.uid;
    _controller.loadFilters(musicianId: uid);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      _controller.reloadRecentlyViewed();
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime now = DateTime.now();
    final DateTime initial = _controller.selectedDate.isBefore(now)
        ? now.add(const Duration(days: 1))
        : _controller.selectedDate;
    final DateTime? picked = await DialogService.pickDate(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      _controller.setDate(picked);
      await _controller.search();
    }
  }

  Future<void> _openFilters() async {
    await DialogService.formSheet<void>(
      context: context,
      title: 'Filters',
      builder: (BuildContext sheetContext) {
        return _BrowseFilterSheet(controller: _controller);
      },
    );
  }

  Future<void> _clearAll(BrowseController controller) async {
    _queryController.clear();
    controller.setQuery('');
    controller.setCity('');
    controller.clearDateFilter();
    controller.setMaxHourlyRate(null);
    controller.setMinRating(null);
    controller.setEquipmentQuery('');
    controller.setMaxDistanceKm(null);
    controller.setFavoritesOnly(false);
    controller.setSort(BrowseSort.price);
    await controller.search();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<BrowseController>.value(
      value: _controller,
      child: AppPageScaffold(
        child: Consumer<BrowseController>(
          builder: (BuildContext context, BrowseController controller, _) {
            final TextTheme textTheme = Theme.of(context).textTheme;
            final String firstName =
                context
                    .watch<AuthController>()
                    .currentUser
                    ?.name
                    .split(' ')
                    .first ??
                'Musician';

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.md,
                    AppSpacing.pageGutter,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.isHome) ...[
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: BandArLogo(
                            size: AppSpacing.logoCompact,
                            compact: true,
                            showWordmark: false,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.isHome
                                      ? AppCopy.t(context, 'findStudio')
                                      : 'Browse studios',
                                  style: textTheme.headlineSmall,
                                ),
                                if (widget.isHome) ...[
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    'Hi, $firstName',
                                    style: textTheme.bodySmall,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const NotificationBell(),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: [
                          Expanded(
                            child: AppSearchBar(
                              controller: _queryController,
                              hint: 'Search studios, cities, gear',
                              onChanged: controller.setQuery,
                              onSubmitted: (_) => controller.search(),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          IconButton(
                            tooltip: 'Pick a date',
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today_outlined),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        children: [
                          if (controller.dateFilterEnabled)
                            AppChip(
                              label: DateTimeUtils.formatDate(
                                controller.selectedDate,
                              ),
                              selected: true,
                              onDeleted: () async {
                                controller.clearDateFilter();
                                await controller.search();
                              },
                            ),
                          AppChip(
                            label: 'Filters',
                            selected:
                                controller.maxHourlyRate != null ||
                                controller.minRating != null ||
                                controller.equipmentQuery.isNotEmpty ||
                                controller.maxDistanceKm != null ||
                                controller.startHour != null,
                            onTap: _openFilters,
                          ),
                          AppChip(
                            label: 'Favorites',
                            selected: controller.favoritesOnly,
                            onTap: () async {
                              controller.setFavoritesOnly(
                                !controller.favoritesOnly,
                              );
                              await controller.search();
                            },
                          ),
                          AppChip(
                            label: 'Near me',
                            selected: controller.userLocation != null,
                            onTap: controller.isLocating
                                ? null
                                : controller.useMyLocation,
                          ),
                          AppChip(
                            label: 'Clear all',
                            onTap: () => _clearAll(controller),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              // ignore: deprecated_member_use
                              value: controller.city.isEmpty
                                  ? ''
                                  : controller.availableCities.contains(
                                      controller.city,
                                    )
                                  ? controller.city
                                  : '',
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'City',
                                isDense: true,
                              ),
                              items: <DropdownMenuItem<String>>[
                                const DropdownMenuItem<String>(
                                  value: '',
                                  child: Text('All cities'),
                                ),
                                ...controller.availableCities.map(
                                  (String city) => DropdownMenuItem(
                                    value: city,
                                    child: Text(city),
                                  ),
                                ),
                              ],
                              onChanged: (String? value) async {
                                controller.setCity(value ?? '');
                                await controller.search();
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: DropdownButtonFormField<BrowseSort>(
                              // ignore: deprecated_member_use
                              value: controller.sort,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Sort',
                                isDense: true,
                              ),
                              items: const <DropdownMenuItem<BrowseSort>>[
                                DropdownMenuItem(
                                  value: BrowseSort.price,
                                  child: Text('Lowest price'),
                                ),
                                DropdownMenuItem(
                                  value: BrowseSort.rating,
                                  child: Text('Highest rating'),
                                ),
                                DropdownMenuItem(
                                  value: BrowseSort.distance,
                                  child: Text('Nearest'),
                                ),
                              ],
                              onChanged: (BrowseSort? value) async {
                                if (value == null) return;
                                controller.setSort(value);
                                if (value == BrowseSort.distance &&
                                    controller.userLocation == null) {
                                  await controller.useMyLocation();
                                } else {
                                  await controller.search();
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${controller.results.length} studio${controller.results.length == 1 ? '' : 's'}',
                        style: textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppSegmentedControl<bool>(
                        selected: controller.showMap,
                        onChanged: controller.setShowMap,
                        segments: const <ButtonSegment<bool>>[
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('List'),
                          ),
                          ButtonSegment<bool>(value: true, label: Text('Map')),
                        ],
                      ),
                    ],
                  ),
                ),
                const AppHairline(),
                Expanded(child: _BrowseResults(controller: controller)),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BrowseResults extends StatelessWidget {
  const _BrowseResults({required this.controller});

  final BrowseController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoading) {
      return const SkeletonList();
    }
    if (controller.errorMessage != null && controller.results.isEmpty) {
      return ErrorState(
        title: 'Studios unavailable',
        message: controller.errorMessage!,
        onRetry: controller.search,
      );
    }
    if (controller.results.isEmpty) {
      return RefreshIndicator(
        onRefresh: controller.search,
        child: const CustomScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverFillRemaining(
              child: EmptyState(
                title: 'No studios found',
                message: 'Try another city, date, or search.',
                icon: Icons.search_off_rounded,
              ),
            ),
          ],
        ),
      );
    }

    final bool showRecent =
        controller.recentlyViewed.isNotEmpty &&
        controller.query.isEmpty &&
        !controller.favoritesOnly;

    return RefreshIndicator(
      onRefresh: () async {
        await controller.reloadRecentlyViewed();
        await controller.search();
      },
      child: PagedSeparatedList(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.sm,
          AppSpacing.pageGutter,
          AppSpacing.lg,
        ),
        headerCount: (showRecent ? 1 : 0) + (controller.showMap ? 1 : 0),
        itemCount: controller.results.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          int cursor = index;
          if (showRecent) {
            if (cursor == 0) {
              return _RecentlyViewedRow(items: controller.recentlyViewed);
            }
            cursor -= 1;
          }
          if (controller.showMap) {
            if (cursor == 0) {
              return StudioMapPanel(
                results: controller.results,
                userLocation: controller.userLocation,
                onStudioTap: (studio) =>
                    context.push(AppRoutes.studioPath(studio.id)),
              );
            }
            cursor -= 1;
          }
          final StudioSearchResult result = controller.results[cursor];
          return StudioResultTile(
            result: result,
            onFavorite: () => controller.toggleFavorite(result.studio.id),
            onTap: () => context.push(AppRoutes.studioPath(result.studio.id)),
          );
        },
      ),
    );
  }
}

class _RecentlyViewedRow extends StatelessWidget {
  const _RecentlyViewedRow({required this.items});

  final List<RecentlyViewedStudio> items;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recently viewed', style: textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          height: AppSpacing.imageCard,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (BuildContext context, int index) {
              final RecentlyViewedStudio studio = items[index];
              return SizedBox(
                width: 168,
                child: SectionCard(
                  padding: EdgeInsets.zero,
                  onTap: () => context.push(AppRoutes.studioPath(studio.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(AppSpacing.radiusMd),
                          ),
                          child: studio.coverUrl == null
                              ? ColoredBox(
                                  color: context.bandar.soft,
                                  child: const Center(
                                    child: Icon(Icons.apartment_outlined),
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: studio.coverUrl!,
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              studio.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall,
                            ),
                            Text(
                              studio.city,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BrowseFilterSheet extends StatefulWidget {
  const _BrowseFilterSheet({required this.controller});

  final BrowseController controller;

  @override
  State<_BrowseFilterSheet> createState() => _BrowseFilterSheetState();
}

class _BrowseFilterSheetState extends State<_BrowseFilterSheet> {
  late final TextEditingController _price;
  late final TextEditingController _equipment;
  late double? _minRating;
  late double? _maxDistance;
  late int? _startHour;

  @override
  void initState() {
    super.initState();
    _price = TextEditingController(
      text: widget.controller.maxHourlyRate?.toStringAsFixed(0) ?? '',
    );
    _equipment = TextEditingController(text: widget.controller.equipmentQuery);
    _minRating = widget.controller.minRating;
    _maxDistance = widget.controller.maxDistanceKm;
    _startHour = widget.controller.startHour;
  }

  @override
  void dispose() {
    _price.dispose();
    _equipment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              TextField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Max hourly rate'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: _equipment,
                decoration: const InputDecoration(
                  labelText: 'Equipment or room',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Minimum rating', style: textTheme.titleSmall),
              Wrap(
                spacing: AppSpacing.xs,
                children: <double?>[null, 3, 4, 4.5].map((double? value) {
                  return AppChip(
                    label: value == null
                        ? 'Any'
                        : '${value.toStringAsFixed(1)}+',
                    selected: _minRating == value,
                    onTap: () => setState(() => _minRating = value),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Max distance', style: textTheme.titleSmall),
              Wrap(
                spacing: AppSpacing.xs,
                children: <double?>[null, 5, 10, 25].map((double? value) {
                  return AppChip(
                    label: value == null
                        ? 'Any'
                        : '${value.toStringAsFixed(0)} km',
                    selected: _maxDistance == value,
                    onTap: () => setState(() => _maxDistance = value),
                  );
                }).toList(),
              ),
              if (widget.controller.dateFilterEnabled) ...[
                const SizedBox(height: AppSpacing.md),
                Text('Start hour', style: textTheme.titleSmall),
                DropdownButtonFormField<int?>(
                  // ignore: deprecated_member_use
                  value: _startHour,
                  decoration: const InputDecoration(labelText: 'Any free hour'),
                  items: <DropdownMenuItem<int?>>[
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Any free hour'),
                    ),
                    ...List<DropdownMenuItem<int?>>.generate(16, (int index) {
                      final int hour = index + 8;
                      return DropdownMenuItem<int?>(
                        value: hour,
                        child: Text('${hour.toString().padLeft(2, '0')}:00'),
                      );
                    }),
                  ],
                  onChanged: (int? value) => setState(() => _startHour = value),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Apply filters',
          onPressed: () async {
            final BrowseController controller = widget.controller;
            controller.setMaxHourlyRate(double.tryParse(_price.text.trim()));
            controller.setEquipmentQuery(_equipment.text);
            controller.setMinRating(_minRating);
            controller.setMaxDistanceKm(_maxDistance);
            controller.setStartHour(_startHour);
            if (_maxDistance != null && controller.userLocation == null) {
              await controller.useMyLocation();
            } else {
              await controller.search();
            }
            if (context.mounted) Navigator.pop(context);
          },
        ),
      ],
    );
  }
}
