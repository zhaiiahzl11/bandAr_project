import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_elevation.dart';
import 'app_spacing.dart';
import 'app_typography.dart';

abstract final class AppTheme {
  static ThemeData get dark =>
      _build(brightness: Brightness.dark, palette: BandArColors.dark);

  static ThemeData get light =>
      _build(brightness: Brightness.light, palette: BandArColors.light);

  static OutlineInputBorder _inputBorder(
    Color color, {
    double width = AppSpacing.hairline,
  }) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      borderSide: BorderSide(color: color, width: width),
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required BandArColors palette,
  }) {
    final bool onDark = brightness == Brightness.dark;
    final TextTheme textTheme = AppTypography.textTheme(onDark: onDark);
    final ColorScheme colorScheme = onDark
        ? ColorScheme.dark(
            primary: AppColors.orange,
            onPrimary: AppColors.textOnOrange,
            secondary: palette.ink,
            onSecondary: palette.canvas,
            surface: palette.elevated,
            onSurface: palette.ink,
            error: AppColors.danger,
            onError: AppColors.textOnDanger,
            outline: palette.border,
          )
        : ColorScheme.light(
            primary: AppColors.orange,
            onPrimary: AppColors.textOnOrange,
            secondary: palette.ink,
            onSecondary: palette.elevated,
            surface: palette.elevated,
            onSurface: palette.ink,
            error: AppColors.danger,
            onError: AppColors.textOnDanger,
            outline: palette.border,
          );

    final RoundedRectangleBorder controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.canvas,
      canvasColor: palette.canvas,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      extensions: <ThemeExtension<dynamic>>[palette],
      splashFactory: InkRipple.splashFactory,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
      hoverColor: palette.soft,
      focusColor: AppColors.orange.withValues(alpha: 0.12),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.transparent,
        elevation: AppElevation.none,
        scrolledUnderElevation: AppElevation.none,
        centerTitle: false,
        systemOverlayStyle: onDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: palette.ink, size: AppSpacing.iconMd),
      ),
      iconTheme: IconThemeData(color: palette.ink, size: AppSpacing.iconMd),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.ink,
          minimumSize: const Size(
            AppSpacing.touchTarget,
            AppSpacing.touchTarget,
          ),
          tapTargetSize: MaterialTapTargetSize.padded,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.elevated,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
        labelStyle: textTheme.bodyMedium?.copyWith(color: palette.muted),
        floatingLabelStyle: textTheme.bodySmall?.copyWith(color: palette.muted),
        errorStyle: textTheme.bodySmall?.copyWith(color: AppColors.danger),
        prefixIconColor: palette.muted,
        suffixIconColor: palette.muted,
        border: _inputBorder(palette.border),
        enabledBorder: _inputBorder(palette.border),
        focusedBorder: _inputBorder(
          AppColors.orange,
          width: AppSpacing.focusBorder,
        ),
        disabledBorder: _inputBorder(palette.border.withValues(alpha: 0.6)),
        errorBorder: _inputBorder(AppColors.danger),
        focusedErrorBorder: _inputBorder(
          AppColors.danger,
          width: AppSpacing.focusBorder,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: AppColors.textOnOrange,
          disabledBackgroundColor: palette.soft,
          disabledForegroundColor: palette.muted,
          elevation: 0,
          shadowColor: AppColors.transparent,
          minimumSize: const Size(AppSpacing.xxxl, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.orange,
          foregroundColor: AppColors.textOnOrange,
          disabledBackgroundColor: palette.soft,
          disabledForegroundColor: palette.muted,
          elevation: 0,
          minimumSize: const Size(AppSpacing.xxxl, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.ink,
          backgroundColor: palette.elevated,
          side: BorderSide(color: palette.border),
          minimumSize: const Size(AppSpacing.xxxl, AppSpacing.buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: controlShape,
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.orangeHot,
          textStyle: textTheme.labelLarge,
          minimumSize: const Size(
            AppSpacing.touchTarget,
            AppSpacing.touchTarget,
          ),
          shape: controlShape,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.soft,
        selectedColor: palette.accentSoft,
        disabledColor: palette.soft,
        labelStyle: textTheme.labelMedium?.copyWith(color: palette.ink),
        secondaryLabelStyle: textTheme.labelMedium?.copyWith(
          color: palette.ink,
        ),
        side: BorderSide(color: palette.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xxs,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.elevated,
        surfaceTintColor: AppColors.transparent,
        alignment: Alignment.center,
        titleTextStyle: textTheme.titleLarge,
        contentTextStyle: textTheme.bodyMedium,
        actionsPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          side: BorderSide(color: palette.border),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.elevated,
        surfaceTintColor: AppColors.transparent,
        modalBackgroundColor: palette.elevated,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusXl),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.elevated,
        surfaceTintColor: AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: palette.border),
        ),
        textStyle: textTheme.bodyMedium,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: textTheme.bodyMedium,
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(palette.elevated),
          surfaceTintColor: const WidgetStatePropertyAll<Color>(
            AppColors.transparent,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
          ),
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.ink,
        textColor: palette.ink,
        contentPadding: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.navBar,
        elevation: 0,
        height: AppSpacing.navBarHeight,
        indicatorColor: palette.accentSoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        surfaceTintColor: AppColors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return textTheme.labelSmall?.copyWith(
            color: selected ? AppColors.orangeHot : palette.muted,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: AppSpacing.iconMd,
            color: selected ? AppColors.orange : palette.muted,
          );
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: palette.toastInfoBg,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.toastInfoFg,
        ),
        actionTextColor: AppColors.orange,
        closeIconColor: palette.toastInfoFg,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        insetPadding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: palette.border),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: palette.border,
        thickness: AppSpacing.hairline,
        space: AppSpacing.hairline,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.orange,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: palette.ink,
        unselectedLabelColor: palette.muted,
        indicatorColor: AppColors.orange,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: palette.border,
        labelStyle: textTheme.titleSmall,
        unselectedLabelStyle: textTheme.titleSmall,
        overlayColor: WidgetStatePropertyAll<Color>(
          AppColors.orange.withValues(alpha: 0.06),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.textOnOrange;
          }
          return palette.elevated;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.orange;
          }
          return palette.soft;
        }),
        trackOutlineColor: WidgetStatePropertyAll<Color>(palette.border),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return AppColors.orange;
          }
          return AppColors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll<Color>(AppColors.textOnOrange),
        side: BorderSide(color: palette.border, width: AppSpacing.focusBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.xxs),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.compact,
          shape: WidgetStatePropertyAll<OutlinedBorder>(controlShape),
          side: WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: palette.border),
          ),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.orangeDeep;
            }
            return palette.ink;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accentSoft;
            }
            return palette.elevated;
          }),
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.elevated,
        headerBackgroundColor: palette.elevated,
        headerForegroundColor: palette.ink,
        surfaceTintColor: AppColors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.elevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: palette.ink,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        ),
        textStyle: textTheme.labelSmall?.copyWith(
          color: onDark ? palette.canvas : AppColors.textOnOrange,
        ),
      ),
    );
  }
}
