import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.helperText,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onToggleObscure,
    this.prefixIcon,
    this.prefixText,
    this.suffixText,
    this.autofillHints,
    this.inputFormatters,
    this.enabled = true,
    this.onFieldSubmitted,
    this.onChanged,
    this.maxLines = 1,
    this.minLines,
    this.showClear = false,
    this.autovalidateMode,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? helperText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final VoidCallback? onToggleObscure;
  final IconData? prefixIcon;
  final String? prefixText;
  final String? suffixText;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final ValueChanged<String>? onFieldSubmitted;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final int? minLines;
  final bool showClear;
  final AutovalidateMode? autovalidateMode;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      autovalidateMode: autovalidateMode,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      enabled: enabled,
      onFieldSubmitted: onFieldSubmitted,
      onChanged: onChanged,
      maxLines: obscureText ? 1 : maxLines,
      minLines: minLines,
      style: Theme.of(context).textTheme.bodyLarge,
      cursorColor: AppColors.orange,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helperText,
        prefixText: prefixText,
        suffixText: suffixText,
        prefixIcon: prefixIcon == null
            ? null
            : Icon(
                prefixIcon,
                size: AppSpacing.iconMd,
                color: context.bandar.muted,
              ),
        suffixIcon: _suffix(context),
      ),
    );
  }

  Widget? _suffix(BuildContext context) {
    if (onToggleObscure != null) {
      return IconButton(
        onPressed: onToggleObscure,
        icon: Icon(
          obscureText
              ? Icons.visibility_outlined
              : Icons.visibility_off_outlined,
          color: context.bandar.muted,
        ),
      );
    }
    if (showClear) {
      return IconButton(
        tooltip: 'Clear',
        onPressed: enabled
            ? () {
                controller.clear();
                onChanged?.call('');
              }
            : null,
        icon: Icon(Icons.close_rounded, color: context.bandar.muted),
      );
    }
    return null;
  }
}

class AppFormGap extends StatelessWidget {
  const AppFormGap({super.key, this.height = AppSpacing.md});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(height: height);
}
