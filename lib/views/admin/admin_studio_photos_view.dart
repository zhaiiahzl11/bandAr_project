import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../core/design_system/design_system.dart';
import '../../core/widgets/app_network_image.dart';
import '../../models/studio_model.dart';
import 'widgets/admin_studio_save_bar.dart';

class AdminStudioPhotosView extends StatefulWidget {
  const AdminStudioPhotosView({super.key});

  @override
  State<AdminStudioPhotosView> createState() => _AdminStudioPhotosViewState();
}

class _AdminStudioPhotosViewState extends State<AdminStudioPhotosView> {
  List<String>? _order;

  List<String> _urls(StudioModel studio) => _order ?? studio.imageUrls;

  bool _dirty(StudioModel studio) {
    final List<String>? order = _order;
    if (order == null) return false;
    if (order.length != studio.imageUrls.length) return true;
    for (int i = 0; i < order.length; i++) {
      if (order[i] != studio.imageUrls[i]) return true;
    }
    return false;
  }

  void _reorder(List<String> urls, int from, int to) {
    if (from == to) return;
    setState(() {
      final List<String> next = List<String>.of(urls);
      final String item = next.removeAt(from);
      next.insert(to, item);
      _order = next;
    });
  }

  Future<void> _upload(AdminStudioController controller) async {
    final XFile? file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (file == null) return;
    final bool ok = await controller.uploadImage(File(file.path));
    if (!mounted) return;
    setState(() => _order = null);
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
  }

  Future<void> _remove(AdminStudioController controller, String url) async {
    final bool confirmed = await DialogService.destructiveConfirm(
      context: context,
      title: 'Remove photo',
      message: 'Remove this studio photo?',
      confirmLabel: 'Remove',
    );
    if (!confirmed || !mounted) return;
    final bool ok = await controller.removeImage(url);
    if (!mounted) return;
    setState(() => _order = null);
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
  }

  Future<void> _save(AdminStudioController controller) async {
    final List<String>? order = _order;
    if (order == null) return;
    final bool ok = await controller.reorderImages(order);
    if (!mounted) return;
    if (ok) setState(() => _order = null);
    final String? message = controller.infoMessage ?? controller.errorMessage;
    if (message != null) {
      ToastService.show(
        context,
        message,
        kind: ok ? ToastKind.success : ToastKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController controller = context
        .watch<AdminStudioController>();
    final StudioModel? studio = controller.studio;
    if (studio == null) {
      return const EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before adding photos.',
      );
    }
    final List<String> urls = _urls(studio);

    return UnsavedChangesGuard(
      isDirty: _dirty(studio),
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Long-press and drag to reorder. The first photo is the cover.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                AppButton(
                  label: 'Add',
                  expanded: false,
                  variant: AppButtonVariant.secondary,
                  onPressed: controller.isSubmitting
                      ? null
                      : () => _upload(controller),
                ),
              ],
            ),
          ),
          Expanded(
            child: urls.isEmpty
                ? EmptyState(
                    title: 'No photos yet',
                    message:
                        'Add a cover photo so musicians can recognize the studio.',
                    actionLabel: 'Add photo',
                    onAction: () => _upload(controller),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: AppSpacing.sm,
                          crossAxisSpacing: AppSpacing.sm,
                          childAspectRatio: 0.86,
                        ),
                    itemCount: urls.length,
                    itemBuilder: (BuildContext context, int index) {
                      final String url = urls[index];
                      return DragTarget<int>(
                        onWillAcceptWithDetails: (DragTargetDetails<int> details) =>
                            details.data != index,
                        onAcceptWithDetails: (DragTargetDetails<int> details) {
                          _reorder(urls, details.data, index);
                        },
                        builder:
                            (
                              BuildContext context,
                              List<int?> candidate,
                              List<dynamic> rejected,
                            ) {
                              return LongPressDraggable<int>(
                                data: index,
                                feedback: Material(
                                  color: Colors.transparent,
                                  child: SizedBox(
                                    width: AppSpacing.imageCard,
                                    height: AppSpacing.imageCard,
                                    child: AppNetworkImage(url: url),
                                  ),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.35,
                                  child: _PhotoTile(
                                    url: url,
                                    label: index == 0
                                        ? 'Cover photo'
                                        : 'Photo ${index + 1}',
                                    highlighted: candidate.isNotEmpty,
                                    onRemove: () =>
                                        _remove(controller, url),
                                  ),
                                ),
                                child: _PhotoTile(
                                  url: url,
                                  label: index == 0
                                      ? 'Cover photo'
                                      : 'Photo ${index + 1}',
                                  highlighted: candidate.isNotEmpty,
                                  onRemove: () => _remove(controller, url),
                                ),
                              );
                            },
                      );
                    },
                  ),
          ),
          AdminStudioSaveBar(
            visible: _dirty(studio),
            saving: controller.isSubmitting,
            onSave: () => _save(controller),
          ),
        ],
      ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.url,
    required this.label,
    required this.highlighted,
    required this.onRemove,
  });

  final String url;
  final String label;
  final bool highlighted;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: highlighted
                    ? Border.all(color: AppColors.orange, width: 2)
                    : null,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusMd),
                ),
              ),
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusMd),
                ),
                child: AppNetworkImage(url: url),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: 'Remove photo',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
