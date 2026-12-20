import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/musician/notification_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/l10n/app_copy.dart';
import '../../core/utils/date_time_utils.dart';
import '../../core/utils/notification_alerts.dart';
import '../../models/booking_model.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../repositories/booking_repository.dart';
import '../../repositories/notification_repository.dart';

class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key});

  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  late final NotificationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = NotificationController();
    final UserModel? user = context.read<AuthController>().currentUser;
    if (user != null) {
      _controller.watchUser(user);
      _syncReminders(user);
    }
  }

  Future<void> _syncReminders(UserModel user) async {
    if (user.isMusician) {
      final List<BookingModel> bookings = await BookingRepository()
          .watchMusicianBookings(user.uid)
          .first;
      await NotificationRepository().syncSessionReminders(
        musicianId: user.uid,
        bookings: bookings,
      );
      return;
    }
    if (user.isAdmin) {
      final List<BookingModel> bookings = await BookingRepository()
          .watchOwnerBookings(user.uid)
          .first;
      await NotificationRepository().syncOwnerSessionReminders(
        ownerId: user.uid,
        bookings: bookings,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openPanel() async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (BuildContext sheetContext) {
        return ChangeNotifierProvider<NotificationController>.value(
          value: _controller,
          child: const _NotificationPanel(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<NotificationController>.value(
      value: _controller,
      child: Consumer<NotificationController>(
        builder: (BuildContext context, NotificationController controller, _) {
          final int unread = controller.unreadCount;
          return IconButton(
            tooltip: AppCopy.t(context, 'notifications'),
            onPressed: _openPanel,
            icon: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: AppColors.orange,
              label: Text(
                unread > 9 ? '9+' : '$unread',
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: AppColors.textOnOrange),
              ),
              child: Icon(
                Icons.notifications_outlined,
                color: context.bandar.ink,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NotificationPanel extends StatelessWidget {
  const _NotificationPanel();

  void _openItem(BuildContext context, NotificationModel item) {
    final UserModel? user = context.read<AuthController>().currentUser;
    Navigator.pop(context);
    if (item.bookingId.isEmpty || user == null) return;
    if (user.isMusician) {
      context.push(AppRoutes.bookingDetailPath(item.bookingId));
      return;
    }
    if (user.isAdmin) {
      context.go(AppRoutes.adminBookingsPending);
      return;
    }
    if (user.isSuperAdmin) {
      context.go(AppRoutes.superAdminModeration);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Consumer<NotificationController>(
          builder: (BuildContext context, NotificationController controller, _) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          AppCopy.t(context, 'notifications'),
                          style: textTheme.titleLarge,
                        ),
                      ),
                      if (controller.unreadCount > 0)
                        AppButton(
                          label: AppCopy.t(context, 'markAllRead'),
                          variant: AppButtonVariant.text,
                          expanded: false,
                          onPressed: controller.markAllRead,
                        ),
                      IconButton(
                        tooltip: AppCopy.t(context, 'close'),
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
                const Divider(height: AppSpacing.hairline),
                Expanded(
                  child: controller.isLoading
                      ? const Padding(
                          padding: EdgeInsets.all(AppSpacing.md),
                          child: LoadingSkeleton(lines: 4),
                        )
                      : controller.errorMessage != null &&
                            controller.items.isEmpty
                      ? ErrorState(
                          title: AppCopy.t(context, 'notificationError'),
                          message: controller.errorMessage!,
                          retryLabel: AppCopy.t(context, 'tryAgain'),
                          onRetry: controller.refresh,
                        )
                      : controller.items.isEmpty
                      ? EmptyState(
                          title: AppCopy.t(context, 'noNotifications'),
                          message: AppCopy.t(context, 'notificationEmpty'),
                          icon: Icons.notifications_none_rounded,
                        )
                      : RefreshIndicator(
                          onRefresh: controller.refresh,
                          child: _GroupedNotificationList(
                            items: controller.items,
                            onOpen: (NotificationModel item) async {
                              await controller.markRead(item);
                              if (!context.mounted) return;
                              _openItem(context, item);
                            },
                            onMarkRead: controller.markRead,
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
}

class _GroupedNotificationList extends StatelessWidget {
  const _GroupedNotificationList({
    required this.items,
    required this.onOpen,
    required this.onMarkRead,
  });

  final List<NotificationModel> items;
  final Future<void> Function(NotificationModel item) onOpen;
  final Future<void> Function(NotificationModel item) onMarkRead;

  @override
  Widget build(BuildContext context) {
    final List<NotificationDayGroup> groups = groupNotificationsByDay(items);
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      itemCount: groups.length,
      itemBuilder: (BuildContext context, int index) {
        final NotificationDayGroup group = groups[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                group.label,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < group.items.length; i++) ...<Widget>[
                      if (i > 0) const Divider(height: AppSpacing.hairline),
                      _NotificationTile(
                        item: group.items[i],
                        onOpen: onOpen,
                        onMarkRead: onMarkRead,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.onOpen,
    required this.onMarkRead,
  });

  final NotificationModel item;
  final Future<void> Function(NotificationModel item) onOpen;
  final Future<void> Function(NotificationModel item) onMarkRead;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    return Dismissible(
      key: ValueKey<String>(item.id),
      direction: item.read
          ? DismissDirection.none
          : DismissDirection.endToStart,
      confirmDismiss: (_) async {
        await onMarkRead(item);
        return false;
      },
      background: Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(right: AppSpacing.md),
          child: Icon(Icons.done_rounded, color: context.bandar.muted),
        ),
      ),
      child: Material(
        color: AppColors.transparent,
        child: InkWell(
          onTap: () => onOpen(item),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Icon(
                    NotificationAlertGroup.iconFor(item.type),
                    color: item.read ? context.bandar.muted : AppColors.orange,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(item.title, style: textTheme.titleSmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(item.message, style: textTheme.bodySmall),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        item.createdAt == null
                            ? AppCopy.t(context, 'justNow')
                            : DateTimeUtils.formatDateTime(item.createdAt!),
                        style: textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                if (!item.read)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.sm,
                      left: AppSpacing.xs,
                    ),
                    child: Container(
                      width: AppSpacing.xs,
                      height: AppSpacing.xs,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.orange,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
