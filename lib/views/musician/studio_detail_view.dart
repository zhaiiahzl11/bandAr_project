import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/studio_booking_grid_controller.dart';
import '../../controllers/musician/studio_detail_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/review_model.dart';
import '../../models/room_model.dart';
import '../../models/studio_model.dart';
import '../../models/user_model.dart';
import '../../repositories/review_repository.dart';
import '../shell/app_page_scaffold.dart';

class StudioDetailView extends StatefulWidget {
  const StudioDetailView({
    super.key,
    required this.studioId,
    this.initialTab = 0,
    this.preferredRoomId,
  });

  final String studioId;
  final int initialTab;
  final String? preferredRoomId;

  @override
  State<StudioDetailView> createState() => _StudioDetailViewState();
}

class _StudioDetailViewState extends State<StudioDetailView> {
  late final StudioDetailController _detailController;
  late final StudioBookingGridController _gridController;
  String? _previewRoomId;

  @override
  void initState() {
    super.initState();
    final String? uid = context.read<AuthController>().currentUser?.uid;
    _detailController = StudioDetailController()
      ..load(widget.studioId, musicianId: uid);
    _gridController = StudioBookingGridController()
      ..load(widget.studioId, preferredRoomId: widget.preferredRoomId);
    _previewRoomId = widget.preferredRoomId;
    if (widget.initialTab == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.replace(
          AppRoutes.bookPath(widget.studioId, widget.preferredRoomId),
        );
      });
    }
  }

  @override
  void dispose() {
    _detailController.dispose();
    _gridController.dispose();
    super.dispose();
  }

  Future<void> _reportReview(ReviewModel review) async {
    final UserModel? user = context.read<AuthController>().currentUser;
    if (user == null) return;
    final String? reason = await DialogService.reason(
      context: context,
      title: 'Report review',
      confirmLabel: 'Submit report',
      hint: 'Why this review should be moderated',
    );
    if (reason == null || !mounted) return;
    try {
      await ReviewRepository().report(
        actor: user,
        review: review,
        reason: reason,
      );
      if (!mounted) return;
      ToastService.show(context, 'Review reported.');
    } catch (error) {
      if (!mounted) return;
      ToastService.show(
        context,
        AuthExceptionMapper.messageOf(error),
        kind: ToastKind.error,
      );
    }
  }

  void _book({String? roomId}) {
    context.push(AppRoutes.bookPath(widget.studioId, roomId ?? _previewRoomId));
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<StudioDetailController>.value(
          value: _detailController,
        ),
        ChangeNotifierProvider<StudioBookingGridController>.value(
          value: _gridController,
        ),
      ],
      child: AppPageScaffold(
        child: Consumer2<StudioDetailController, StudioBookingGridController>(
          builder: (context, detail, grid, _) {
            if (detail.isLoading && detail.studio == null) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: LoadingSkeleton(lines: 5),
              );
            }
            if (detail.studio == null) {
              return ErrorState(
                title: 'Studio unavailable',
                message: detail.errorMessage ?? 'This studio cannot be opened.',
                onRetry: () => _detailController.load(widget.studioId),
              );
            }

            final StudioModel studio = detail.studio!;
            final String? roomId =
                _previewRoomId ??
                grid.preferredRoomId ??
                (grid.rooms.isEmpty ? null : grid.rooms.first.id);

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pageGutter,
                    AppSpacing.sm,
                    AppSpacing.pageGutter,
                    AppSpacing.sm,
                  ),
                  child: AppBackHeader(
                    title: studio.name,
                    onBack: () => context.pop(),
                    titleTrailing: IconButton(
                      tooltip: detail.isFavorite
                          ? 'Remove favorite'
                          : 'Save favorite',
                      onPressed: detail.toggleFavorite,
                      icon: Icon(
                        detail.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: detail.isFavorite
                            ? AppColors.orangeHot
                            : context.bandar.ink,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageGutter,
                      AppSpacing.md,
                      AppSpacing.pageGutter,
                      AppSpacing.xl,
                    ),
                    children: [
                      _PhotoCarousel(studio: studio),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '${studio.address}, ${studio.city}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        studio.isRequestToBook
                            ? 'Request to book · studio replies within ${BookingEngineConstants.requestTtlLabel}'
                            : 'Instant book · ${BookingEngineConstants.holdTtlLabel} payment hold',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (studio.reviewCount > 0 || detail.reviews.isNotEmpty)
                        Text(
                          '${(studio.reviewCount > 0 ? studio.averageRating : _reviewAverage(detail.reviews)).toStringAsFixed(1)}★ · ${studio.reviewCount > 0 ? studio.reviewCount : detail.reviews.length} reviews',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if ((studio.description ?? '').trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          studio.description ?? '',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      const AppSectionLabel('House rules'),
                      Text(
                        studio.houseRules.isEmpty
                            ? 'No house rules listed yet.'
                            : studio.houseRules,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const AppSectionLabel('Cancellation'),
                      Text(
                        studio.cancellationPolicy.isEmpty
                            ? 'No cancellation policy listed yet.'
                            : studio.cancellationPolicy,
                      ),
                      Text(
                        '${studio.cancellationHoursNotice}h notice · ${studio.refundPercent.toStringAsFixed(0)}% refund',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const AppSectionLabel('Equipment'),
                      Text(
                        _equipmentNames(detail.rooms).isEmpty
                            ? 'No equipment add-ons listed yet.'
                            : _equipmentNames(detail.rooms).join(', '),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const AppSectionLabel('Live availability'),
                      if (grid.isLoading && grid.rooms.isEmpty)
                        const LoadingSkeleton(lines: 4)
                      else if (grid.rooms.isEmpty)
                        Text(
                          grid.errorMessage ??
                              'Availability is not available yet.',
                          style: Theme.of(context).textTheme.bodySmall,
                        )
                      else ...[
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: grid.rooms.map((RoomModel room) {
                            return AppChip(
                              label: room.name,
                              selected: room.id == roomId,
                              onTap: () {
                                setState(() => _previewRoomId = room.id);
                                grid.selectRoom(room.id);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                DateTimeUtils.formatDate(grid.selectedDate),
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                            ),
                            IconButton(
                              onPressed: () => grid.shiftDate(-1),
                              icon: const Icon(Icons.chevron_left),
                            ),
                            IconButton(
                              onPressed: () => grid.shiftDate(1),
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                        if (grid.isRefreshingSlots)
                          const LinearProgressIndicator(
                            minHeight: AppSpacing.indicator,
                            color: AppColors.orange,
                          ),
                        const SizedBox(height: AppSpacing.sm),
                        TimeSlotPicker(
                          hours: grid.slotHours,
                          stateOf: (int hour) =>
                              _slotState(grid.cellStates[roomId]?[hour]),
                          onSelect: (_) => _book(roomId: roomId),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Tap a free hour to start booking. Open slots are live.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      const AppSectionLabel('Rooms'),
                      if (detail.rooms.isEmpty)
                        const EmptyState(
                          title: 'No rooms yet',
                          message: 'This studio has no active rooms available for booking.',
                          icon: Icons.meeting_room_outlined,
                        )
                      else
                        ...detail.rooms.map((RoomModel room) {
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.sm,
                            ),
                            child: SectionCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    room.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                  Text(
                                    'Capacity ${room.capacity} · ${DateTimeUtils.formatMoney(room.hourlyRate)}/hr',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                  if (room.equipmentAddons.isNotEmpty) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      room.equipmentAddons
                                          .map(
                                            (addon) =>
                                                '${addon.name} (${DateTimeUtils.formatMoney(addon.fee)})',
                                          )
                                          .join(', '),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                  const SizedBox(height: AppSpacing.md),
                                  AppButton(
                                    label: 'Book this room',
                                    onPressed: () => _book(roomId: room.id),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: AppSpacing.lg),
                      const AppSectionLabel('Reviews'),
                      if (detail.reviews.isEmpty)
                        const Text('No reviews yet.')
                      else
                        ...detail.reviews.take(8).map((ReviewModel review) {
                          final String? uid = context
                              .read<AuthController>()
                              .currentUser
                              ?.uid;
                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  review.musicianName,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                RatingStars(
                                  value: review.rating,
                                  size: AppSpacing.iconSm,
                                ),
                                if (review.comment.trim().isNotEmpty)
                                  Text(
                                    review.comment,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                if (review.ownerReply.trim().isNotEmpty)
                                  Text(
                                    'Studio reply: ${review.ownerReply}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                if (uid != null && uid != review.musicianId)
                                  AppButton(
                                    label: 'Report',
                                    variant: AppButtonVariant.text,
                                    expanded: false,
                                    onPressed: () => _reportReview(review),
                                  ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.bandar.elevated,
                    border: Border(
                      top: BorderSide(color: context.bandar.border),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageGutter,
                        AppSpacing.md,
                        AppSpacing.pageGutter,
                        AppSpacing.md,
                      ),
                      child: AppButton(
                        label: studio.isRequestToBook
                            ? 'Request a session'
                            : 'Book a session',
                        onPressed: detail.rooms.isEmpty ? null : () => _book(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  TimeSlotState _slotState(SlotCellState? state) {
    return switch (state) {
      SlotCellState.selected => TimeSlotState.selected,
      SlotCellState.pending => TimeSlotState.pending,
      SlotCellState.booked => TimeSlotState.booked,
      SlotCellState.closed => TimeSlotState.closed,
      _ => TimeSlotState.available,
    };
  }

  List<String> _equipmentNames(List<RoomModel> rooms) {
    final Set<String> names = <String>{};
    for (final RoomModel room in rooms) {
      for (final addon in room.equipmentAddons) {
        if (addon.name.trim().isNotEmpty) names.add(addon.name.trim());
      }
    }
    return names.toList()..sort();
  }

  double _reviewAverage(List<ReviewModel> items) {
    if (items.isEmpty) return 0;
    final int total = items.fold<int>(
      0,
      (int sum, ReviewModel review) => sum + review.rating,
    );
    return total / items.length;
  }
}

class _PhotoCarousel extends StatefulWidget {
  const _PhotoCarousel({required this.studio});

  final StudioModel studio;

  @override
  State<_PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<_PhotoCarousel> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final List<String> urls = widget.studio.imageUrls;
    return Column(
      children: [
        Hero(
          tag: 'studio-cover-${widget.studio.id}',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: urls.isEmpty
                  ? ColoredBox(
                      color: context.bandar.soft,
                      child: Icon(
                        Icons.apartment_outlined,
                        color: context.bandar.muted,
                        size: AppSpacing.iconLg,
                      ),
                    )
                  : PageView.builder(
                      itemCount: urls.length,
                      onPageChanged: (int value) =>
                          setState(() => _index = value),
                      itemBuilder: (BuildContext context, int index) {
                        return CachedNetworkImage(
                          imageUrl: urls[index],
                          fit: BoxFit.cover,
                        );
                      },
                    ),
            ),
          ),
        ),
        if (urls.length > 1) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${_index + 1} / ${urls.length}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}
