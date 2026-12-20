import 'dart:async';

import 'package:flutter/material.dart';

import '../../widgets/app_bottom_sheet.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_network_image.dart';
import '../../widgets/app_text_field.dart';
import '../tokens/app_colors.dart';
import '../tokens/app_elevation.dart';
import '../tokens/app_motion.dart';
import '../tokens/app_spacing.dart';

/// The only dialog, sheet, and picker entry point for BandAr.
abstract final class DialogService {
  static Future<bool> confirm({
    required BuildContext context,
    required String title,
    required String message,
    String cancelLabel = 'Cancel',
    String confirmLabel = 'Confirm',
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AppDialog(
          title: title,
          content: Text(message),
          actions: <Widget>[
            AppButton(
              label: cancelLabel,
              variant: AppButtonVariant.secondary,
              onPressed: () => Navigator.pop(dialogContext, false),
            ),
            AppButton(
              label: confirmLabel,
              onPressed: () => Navigator.pop(dialogContext, true),
            ),
          ],
        );
      },
    );
    return result == true;
  }

  static Future<bool> destructiveConfirm({
    required BuildContext context,
    required String title,
    required String message,
    String cancelLabel = 'Cancel',
    String confirmLabel = 'Delete',
    String? impact,
    String? typeToConfirm,
    bool holdToConfirm = true,
  }) async {
    final bool? result = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _DestructiveConfirmDialog(
          title: title,
          message: message,
          cancelLabel: cancelLabel,
          confirmLabel: confirmLabel,
          impact: impact,
          typeToConfirm: typeToConfirm,
          holdToConfirm: holdToConfirm,
        );
      },
    );
    return result == true;
  }

  static Future<void> info({
    required BuildContext context,
    required String title,
    required String message,
    String closeLabel = 'OK',
    Widget? content,
  }) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return _AppDialog(
          title: title,
          content: content ?? Text(message),
          actions: <Widget>[
            AppButton(
              label: closeLabel,
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        );
      },
    );
  }

  static Future<void> success({
    required BuildContext context,
    required String title,
    required String message,
    String closeLabel = 'Done',
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return _AppDialog(
          title: title,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.success,
                size: AppSpacing.iconLg,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
          actions: <Widget>[
            AppButton(
              label: closeLabel,
              onPressed: () => Navigator.pop(dialogContext),
            ),
          ],
        );
      },
    );
  }

  static Future<T?> formSheet<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    String? title,
  }) {
    return showAppBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.88,
          child: AppBottomSheetScaffold(
            title: title,
            expand: true,
            child: builder(sheetContext),
          ),
        );
      },
    );
  }

  static Future<void> blockingProgress(BuildContext context) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: CircularProgressIndicator(color: AppColors.orange),
            ),
          ),
        );
      },
    );
  }

  static Future<T?> picker<T>({
    required BuildContext context,
    required WidgetBuilder builder,
  }) {
    return showDialog<T>(context: context, builder: builder);
  }

  static Future<DateTime?> pickDate({
    required BuildContext context,
    required DateTime initialDate,
    required DateTime firstDate,
    required DateTime lastDate,
  }) {
    return showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );
  }

  static Future<TimeOfDay?> pickTime({
    required BuildContext context,
    required TimeOfDay initialTime,
  }) {
    return showTimePicker(context: context, initialTime: initialTime);
  }

  static Future<String?> reason({
    required BuildContext context,
    required String title,
    required String confirmLabel,
    String cancelLabel = 'Cancel',
    String fieldLabel = 'Reason',
    String? hint,
    bool destructive = true,
  }) async {
    final String? value = await formSheet<String>(
      context: context,
      title: title,
      builder: (BuildContext sheetContext) {
        return _ReasonForm(
          cancelLabel: cancelLabel,
          confirmLabel: confirmLabel,
          fieldLabel: fieldLabel,
          hint: hint,
          destructive: destructive,
        );
      },
    );
    if (value == null || value.trim().isEmpty) return null;
    return value.trim();
  }

  static Future<T?> sidePanel<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    double width = AppSpacing.sidePanel,
  }) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    if (screenWidth >= AppSpacing.compactBreakpoint) {
      return showGeneralDialog<T>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Dismiss',
        barrierColor: context.bandar.overlay,
        transitionDuration: AppMotion.normal,
        pageBuilder:
            (
              BuildContext dialogContext,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
            ) {
              return Align(
                alignment: Alignment.centerRight,
                child: Material(
                  color: dialogContext.bandar.elevated,
                  elevation: AppElevation.high,
                  shadowColor: AppColors.shadow,
                  child: SizedBox(
                    width: width.clamp(AppSpacing.panelMinWidth, screenWidth),
                    height: double.infinity,
                    child: builder(dialogContext),
                  ),
                ),
              );
            },
        transitionBuilder:
            (
              BuildContext context,
              Animation<double> animation,
              Animation<double> secondaryAnimation,
              Widget child,
            ) {
              final Animation<Offset> slide =
                  Tween<Offset>(
                    begin: const Offset(1, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(parent: animation, curve: AppMotion.curve),
                  );
              return SlideTransition(position: slide, child: child);
            },
      );
    }

    return showAppBottomSheet<T>(
      context: context,
      builder: (BuildContext sheetContext) {
        return SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.88,
          child: builder(sheetContext),
        );
      },
    );
  }

  static Future<void> imagePreview({
    required BuildContext context,
    required String url,
  }) {
    return info(
      context: context,
      title: 'Payment proof',
      message: '',
      content: InteractiveViewer(child: AppNetworkImage(url: url)),
    );
  }
}

class _ReasonForm extends StatefulWidget {
  const _ReasonForm({
    required this.cancelLabel,
    required this.confirmLabel,
    required this.fieldLabel,
    required this.destructive,
    this.hint,
  });

  final String cancelLabel;
  final String confirmLabel;
  final String fieldLabel;
  final String? hint;
  final bool destructive;

  @override
  State<_ReasonForm> createState() => _ReasonFormState();
}

class _ReasonFormState extends State<_ReasonForm> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppTextField(
          controller: _controller,
          label: widget.fieldLabel,
          hint: widget.hint,
          maxLines: 4,
        ),
        const Spacer(),
        Row(
          children: <Widget>[
            Expanded(
              child: AppButton(
                label: widget.cancelLabel,
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: AppButton(
                label: widget.confirmLabel,
                variant: widget.destructive
                    ? AppButtonVariant.destructive
                    : AppButtonVariant.primary,
                onPressed: () => Navigator.pop(context, _controller.text),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DestructiveConfirmDialog extends StatefulWidget {
  const _DestructiveConfirmDialog({
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    required this.holdToConfirm,
    this.impact,
    this.typeToConfirm,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final String? impact;
  final String? typeToConfirm;
  final bool holdToConfirm;

  @override
  State<_DestructiveConfirmDialog> createState() =>
      _DestructiveConfirmDialogState();
}

class _DestructiveConfirmDialogState extends State<_DestructiveConfirmDialog> {
  final TextEditingController _typed = TextEditingController();
  Timer? _holdTimer;
  double _holdProgress = 0;
  bool _holding = false;

  bool get _typedOk {
    final String? expected = widget.typeToConfirm;
    if (expected == null || expected.isEmpty) return true;
    return _typed.text.trim() == expected;
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _typed.dispose();
    super.dispose();
  }

  void _startHold() {
    if (!_typedOk) return;
    _holding = true;
    const int ticks = 12;
    int elapsed = 0;
    _holdTimer?.cancel();
    _holdTimer = Timer.periodic(
      Duration(milliseconds: AppMotion.holdToConfirm.inMilliseconds ~/ ticks),
      (Timer timer) {
        elapsed += 1;
        setState(() => _holdProgress = elapsed / ticks);
        if (elapsed >= ticks) {
          timer.cancel();
          Navigator.pop(context, true);
        }
      },
    );
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    if (!_holding) return;
    setState(() {
      _holding = false;
      _holdProgress = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return _AppDialog(
      title: widget.title,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(widget.message),
          if (widget.impact != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.impact!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.danger),
            ),
          ],
          if (widget.typeToConfirm != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _typed,
              label: 'Type ${widget.typeToConfirm} to confirm',
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (widget.holdToConfirm) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Hold ${widget.confirmLabel} to confirm.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            LinearProgressIndicator(value: _holdProgress),
          ],
        ],
      ),
      actions: <Widget>[
        AppButton(
          label: widget.cancelLabel,
          variant: AppButtonVariant.secondary,
          onPressed: () => Navigator.pop(context, false),
        ),
        Listener(
          onPointerDown: widget.holdToConfirm && _typedOk
              ? (_) => _startHold()
              : null,
          onPointerUp: widget.holdToConfirm ? (_) => _cancelHold() : null,
          onPointerCancel: widget.holdToConfirm ? (_) => _cancelHold() : null,
          child: AppButton(
            label: widget.confirmLabel,
            variant: AppButtonVariant.destructive,
            onPressed: !_typedOk
                ? null
                : widget.holdToConfirm
                ? () {}
                : () => Navigator.pop(context, true),
          ),
        ),
      ],
    );
  }
}

class _AppDialog extends StatelessWidget {
  const _AppDialog({
    required this.title,
    required this.content,
    required this.actions,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: content,
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      actions: <Widget>[
        SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              for (int i = 0; i < actions.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(height: AppSpacing.xs),
                actions[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}
