import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_motion.dart';
import '../theme/app_spacing.dart';

/// Shimmer placeholder used instead of a page-level spinner.
class LoadingSkeleton extends StatefulWidget {
  const LoadingSkeleton({super.key, this.lines = 4, this.card = true});

  final int lines;
  final bool card;

  @override
  State<LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: AppMotion.shimmer)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      liveRegion: true,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < widget.lines; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: AppSpacing.sm),
                _SkeletonBlock(
                  progress: _controller.value,
                  height: i == 0
                      ? AppSpacing.skeletonTitle
                      : AppSpacing.skeletonLine,
                  widthFactor: i.isEven ? 1 : 0.72,
                  card: widget.card && i == 0,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (_, _) => const LoadingSkeleton(lines: 3),
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({
    required this.progress,
    required this.height,
    required this.widthFactor,
    required this.card,
  });

  final double progress;
  final double height;
  final double widthFactor;
  final bool card;

  @override
  Widget build(BuildContext context) {
    final BandArColors colors = context.bandar;
    return Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        child: Container(
          height: card ? AppSpacing.xxl : height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            gradient: LinearGradient(
              begin: Alignment(-1 + progress * 2, 0),
              end: Alignment(progress * 2, 0),
              colors: <Color>[colors.soft, colors.elevated, colors.soft],
            ),
          ),
        ),
      ),
    );
  }
}
