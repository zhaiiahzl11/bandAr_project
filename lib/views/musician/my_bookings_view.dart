import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/my_bookings_controller.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/l10n/app_copy.dart';
import '../../core/utils/date_time_utils.dart';
import '../notifications/notification_bell.dart';
import '../../core/widgets/paged_separated_list.dart';
import '../../models/booking_model.dart';
import '../shell/app_page_scaffold.dart';

class MyBookingsView extends StatefulWidget {
  const MyBookingsView({super.key});

  @override
  State<MyBookingsView> createState() => _MyBookingsViewState();
}

class _MyBookingsViewState extends State<MyBookingsView>
    with SingleTickerProviderStateMixin {
  late final MyBookingsController _controller;
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _controller = MyBookingsController();
    final String? uid = context.read<AuthController>().currentUser?.uid;
    if (uid != null) {
      _controller.watch(uid);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<MyBookingsController>.value(
      value: _controller,
      child: AppPageScaffold(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageGutter,
                AppSpacing.md,
                AppSpacing.pageGutter,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppCopy.t(context, 'bookings'),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      const NotificationBell(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TabBar(
                    controller: _tabs,
                    tabAlignment: TabAlignment.fill,
                    tabs: [
                      Tab(text: AppCopy.t(context, 'upcoming')),
                      Tab(text: AppCopy.t(context, 'past')),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Consumer<MyBookingsController>(
                builder: (context, controller, _) {
                  if (controller.isLoading) {
                    return const SkeletonList();
                  }
                  if (controller.errorMessage != null &&
                      controller.bookings.isEmpty) {
                    return ErrorState(
                      title: 'Bookings unavailable',
                      message: controller.errorMessage!,
                      onRetry: controller.refresh,
                    );
                  }
                  return TabBarView(
                    controller: _tabs,
                    children: [
                      _BookingList(
                        bookings: controller.upcoming,
                        emptyTitle: 'No upcoming sessions',
                        emptyMessage: 'Book a studio to see it here.',
                        onRefresh: controller.refresh,
                      ),
                      _BookingList(
                        bookings: controller.past,
                        emptyTitle: 'No past bookings',
                        emptyMessage: 'Past sessions will appear here.',
                        onRefresh: controller.refresh,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BookingList extends StatelessWidget {
  const _BookingList({
    required this.bookings,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onRefresh,
  });

  final List<BookingModel> bookings;
  final String emptyTitle;
  final String emptyMessage;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (bookings.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverFillRemaining(
              child: EmptyState(title: emptyTitle, message: emptyMessage),
            ),
          ],
        ),
      );
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: PagedSeparatedList(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pageGutter,
          AppSpacing.md,
          AppSpacing.pageGutter,
          AppSpacing.lg,
        ),
        itemCount: bookings.length,
        separatorBuilder: (context, index) =>
            const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, index) {
          final BookingModel booking = bookings[index];
          return SectionCard(
            onTap: () => context.push(AppRoutes.bookingDetailPath(booking.id)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        booking.studioName,
                        style: textTheme.titleMedium,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StatusBadge(status: booking.status),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${booking.roomName} · ${booking.studioCity}',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        DateTimeUtils.formatStudioDateTime(booking.startAt),
                        style: textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      DateTimeUtils.formatMoney(booking.total),
                      style: textTheme.titleSmall,
                    ),
                  ],
                ),
                if (booking.splitCount > 1)
                  Text(
                    '${booking.splitCount} people · ${DateTimeUtils.formatMoney(booking.splitShare)} each',
                    style: textTheme.bodySmall,
                  ),
                if (booking.holdExpiresAt != null &&
                    (booking.status == BookingStatus.awaitingPayment ||
                        booking.status == BookingStatus.requested))
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxs),
                    child: Text(
                      booking.status == BookingStatus.requested
                          ? 'Request expires ${DateTimeUtils.formatStudioDateTime(booking.holdExpiresAt!)}'
                          : 'Hold expires ${DateTimeUtils.formatStudioDateTime(booking.holdExpiresAt!)}',
                      style: textTheme.bodySmall,
                    ),
                  ),
                if (booking.canRebook)
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton(
                      label: 'Rebook',
                      variant: AppButtonVariant.text,
                      expanded: false,
                      onPressed: () => context.push(
                        AppRoutes.bookPath(booking.studioId, booking.roomId),
                      ),
                    ),
                  ),
                if (booking.awaitsPaymentProof)
                  Align(
                    alignment: Alignment.centerRight,
                    child: AppButton(
                      label: booking.status == BookingStatus.paymentRejected
                          ? 'Submit corrected payment'
                          : 'Complete payment',
                      variant: AppButtonVariant.text,
                      expanded: false,
                      onPressed: () =>
                          context.push(AppRoutes.paymentPath(booking.id)),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
