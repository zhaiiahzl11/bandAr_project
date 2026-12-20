import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../controllers/admin/admin_studio_controller.dart';
import '../../controllers/auth_controller.dart';
import '../../core/constants/app_routes.dart';
import '../../core/design_system/design_system.dart';
import '../../core/utils/auth_exceptions.dart';
import '../../core/utils/date_time_utils.dart';
import '../../models/review_model.dart';
import '../../models/studio_model.dart';
import '../../repositories/review_repository.dart';

class AdminStudioReviewsView extends StatefulWidget {
  const AdminStudioReviewsView({super.key, this.onNeedProfile});

  final VoidCallback? onNeedProfile;

  @override
  State<AdminStudioReviewsView> createState() => _AdminStudioReviewsViewState();
}

class _AdminStudioReviewsViewState extends State<AdminStudioReviewsView> {
  final ReviewRepository _reviews = ReviewRepository();
  List<ReviewModel> _items = <ReviewModel>[];
  bool _loading = false;
  String? _error;
  String? _loadedStudioId;

  Future<void> _load(String studioId) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<ReviewModel> reviews = await _reviews.getForStudio(
        studioId,
        includeHidden: true,
      );
      if (!mounted) return;
      setState(() {
        _items = reviews;
        _loadedStudioId = studioId;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = AuthExceptionMapper.messageOf(error);
        _loading = false;
      });
    }
  }

  Future<void> _report(ReviewModel review) async {
    final String? reason = await DialogService.reason(
      context: context,
      title: 'Report review',
      confirmLabel: 'Submit report',
      hint: 'Why this review should be moderated',
    );
    if (reason == null || !mounted) return;
    final user = context.read<AuthController>().currentUser;
    if (user == null) return;
    try {
      await _reviews.report(actor: user, review: review, reason: reason);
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

  Future<void> _reply(StudioModel studio, ReviewModel review) async {
    final TextEditingController reply = TextEditingController(
      text: review.ownerReply,
    );
    final bool? saved = await DialogService.formSheet<bool>(
      context: context,
      title: review.ownerReply.trim().isEmpty
          ? 'Reply to review'
          : 'Edit reply',
      builder: (BuildContext dialogContext) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: reply,
              label: 'Reply',
              minLines: 2,
              maxLines: 4,
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => Navigator.pop(dialogContext, false),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: AppButton(
                    label: 'Save',
                    onPressed: () => Navigator.pop(dialogContext, true),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
    final String text = reply.text.trim();
    reply.dispose();
    if (saved != true || !mounted) return;
    if (text.isEmpty) {
      ToastService.show(context, 'A reply is required.', kind: ToastKind.error);
      return;
    }

    final String? ownerId = context.read<AuthController>().currentUser?.uid;
    if (ownerId == null) return;
    try {
      await _reviews.reply(
        studio: studio,
        ownerId: ownerId,
        review: review,
        reply: text,
      );
      if (!mounted) return;
      ToastService.show(context, 'Reply saved.', kind: ToastKind.success);
      await _load(studio.id);
    } catch (error) {
      if (!mounted) return;
      ToastService.show(
        context,
        AuthExceptionMapper.messageOf(error),
        kind: ToastKind.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final AdminStudioController studioCtrl = context
        .watch<AdminStudioController>();
    final TextTheme textTheme = Theme.of(context).textTheme;
    final StudioModel? studio = studioCtrl.studio;

    if (studio == null) {
      return EmptyState(
        title: 'Studio profile needed',
        message: 'Create the studio profile before reviewing feedback.',
        actionLabel: 'Create profile',
        onAction:
            widget.onNeedProfile ??
            () => context.go(AppRoutes.adminStudioProfile),
      );
    }

    if (_loadedStudioId != studio.id && !_loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _loadedStudioId != studio.id && !_loading) {
          _load(studio.id);
        }
      });
    }

    if (_loading && _items.isEmpty) {
      return const SkeletonList();
    }

    return RefreshIndicator(
      onRefresh: () => _load(studio.id),
      child: _items.isEmpty
          ? CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverFillRemaining(
                  child: EmptyState(
                    title: _error ?? 'No reviews yet',
                    message:
                        _error ??
                        'Musician reviews for this studio will show here.',
                    icon: Icons.reviews_outlined,
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              itemCount: _items.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: AppSpacing.sm),
              itemBuilder: (BuildContext context, int index) {
                final ReviewModel review = _items[index];
                return SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(review.musicianName, style: textTheme.titleSmall),
                      RatingStars(
                        value: review.rating,
                        size: AppSpacing.iconSm,
                      ),
                      if (review.createdAt != null)
                        Text(
                          DateTimeUtils.formatDateTime(review.createdAt!),
                          style: textTheme.bodySmall,
                        ),
                      if (review.hidden)
                        Text(
                          'Hidden by Super Admin',
                          style: textTheme.bodySmall,
                        ),
                      if (review.comment.trim().isNotEmpty)
                        Text(review.comment, style: textTheme.bodyMedium),
                      if (review.ownerReply.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Your reply: ${review.ownerReply}',
                          style: textTheme.bodySmall,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(
                              label: 'Report',
                              variant: AppButtonVariant.secondary,
                              onPressed: () => _report(review),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: review.ownerReply.trim().isEmpty
                                  ? 'Reply'
                                  : 'Edit reply',
                              onPressed: () => _reply(studio, review),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
