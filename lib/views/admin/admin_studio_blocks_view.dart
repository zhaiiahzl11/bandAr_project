import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/room_model.dart';
import '../../models/schedule_block_model.dart';
import 'admin_block_sheet.dart';

class AdminStudioBlocksView extends StatelessWidget {
  const AdminStudioBlocksView({super.key});

  String _roomName(AdminStudioController controller, String roomId) {
    for (final RoomModel room in controller.rooms) {
      if (room.id == roomId) return room.name;
    }
    return roomId;
  }

  Future<void> _remove(
    BuildContext context,
    AdminStudioController controller,
    ScheduleBlockModel block,
  ) async {
    final String roomName = _roomName(controller, block.roomId);
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: 'Remove block',
      message: 'Remove this blocked period from $roomName?',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !context.mounted) return;
    final bool ok = await controller.deleteBlock(block.id);
    if (!context.mounted) return;
    if (ok) {
      ToastService.success(context, 'Blocked period removed.');
    } else if (controller.errorMessage != null) {
      ToastService.error(context, controller.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    if (controller.studio == null) {
      return const EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before blocking dates.',
      );
    }

    return Column(
      children: <Widget>[
        Expanded(
          child: controller.blocks.isEmpty
              ? EmptyState(
                  title: 'No blocked dates',
                  message: 'Block a room when it is unavailable for booking.',
                  actionLabel: 'Add block',
                  onAction: () => promptAdminBlock(context),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  itemCount: controller.blocks.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (BuildContext context, int index) {
                    final ScheduleBlockModel block = controller.blocks[index];
                    return AppCard(
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  _roomName(controller, block.roomId),
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  '${DateTimeUtils.formatStudioDateTime(block.startAt, timeZone: controller.studio?.timezone)} – ${DateTimeUtils.formatStudioTime(block.endAt, timeZone: controller.studio?.timezone)}',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                                if (block.reason.isNotEmpty)
                                  Text(
                                    block.reason,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Remove block',
                            onPressed: () =>
                                _remove(context, controller, block),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        if (controller.blocks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: AppButton(
              label: 'Add block',
              onPressed: () => promptAdminBlock(context),
            ),
          ),
      ],
    );
  }
}
