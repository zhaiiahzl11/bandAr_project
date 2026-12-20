import 'package:flutter/material.dart';

/// Brand accents shared by light and dark themes.
abstract final class AppColors {
  static const Color orange = Color(0xFFE85D04);
  static const Color orangeHot = Color(0xFFC2410C);
  static const Color orangeDeep = Color(0xFF9A3412);
  static const Color accentSoft = Color(0xFFFFF1E8);

  static const Color success = Color(0xFF0F7B4C);
  static const Color warning = Color(0xFFB45309);
  static const Color danger = Color(0xFFC0352B);
  static const Color info = Color(0xFF1D6A8A);

  static const Color textOnOrange = Color(0xFFFFFFFF);
  static const Color textOnCream = Color(0xFF12141A);
  static const Color textOnDanger = Color(0xFFFFFFFF);
  static const Color textOnSuccess = Color(0xFFFFFFFF);
  static const Color textOnWarning = Color(0xFFFFFFFF);
  static const Color textOnInfo = Color(0xFFFFFFFF);
  static const Color shadow = Color(0xFF000000);
  static const Color previewDark = Color(0xFF090B0E);
  static const Color previewLight = Color(0xFFE7E9ED);

  /// Legacy canvas constants (prefer [of] / ThemeExtension).
  static const Color charcoal = Color(0xFF12141A);
  static const Color charcoalElevated = Color(0xFF171A21);
  static const Color charcoalSoft = Color(0xFF22262F);
  static const Color cream = Color(0xFFF4F5F7);
  static const Color creamMuted = Color(0xFFE8EAEE);
  static const Color creamDeep = Color(0xFFD5D9E0);
  static const Color textPrimary = Color(0xFFF4F6F8);
  static const Color textSecondary = Color(0xFF9AA3AE);
  static const Color borderSubtle = Color(0x332A303A);
  static const Color overlay = Color(0x99000000);
  static const Color transparent = Color(0x00000000);

  static BandArColors of(BuildContext context) {
    final BandArColors? ext = Theme.of(context).extension<BandArColors>();
    assert(ext != null, 'BandArColors missing from ThemeData.extensions');
    return ext ?? BandArColors.dark;
  }
}

@immutable
class BandArColors extends ThemeExtension<BandArColors> {
  const BandArColors({
    required this.canvas,
    required this.elevated,
    required this.soft,
    required this.ink,
    required this.muted,
    required this.border,
    required this.overlay,
    required this.navBar,
    required this.gridLine,
    required this.accentSoft,
    required this.raised,
    required this.toastInfoBg,
    required this.toastInfoFg,
  });

  final Color canvas;
  final Color elevated;
  final Color soft;
  final Color ink;
  final Color muted;
  final Color border;
  final Color overlay;
  final Color navBar;
  final Color gridLine;
  final Color accentSoft;
  final Color raised;
  final Color toastInfoBg;
  final Color toastInfoFg;

  static const BandArColors dark = BandArColors(
    canvas: Color(0xFF0B0D11),
    elevated: Color(0xFF161A21),
    raised: Color(0xFF1E2430),
    soft: Color(0xFF242A35),
    ink: Color(0xFFF5F7FA),
    muted: Color(0xFF9AA3AE),
    border: Color(0xFF2E3542),
    overlay: Color(0x99000000),
    navBar: Color(0xFF12151B),
    gridLine: Color(0xFFF5F7FA),
    accentSoft: Color(0xFF3A2418),
    toastInfoBg: Color(0xFF1E2430),
    toastInfoFg: Color(0xFFF5F7FA),
  );

  static const BandArColors light = BandArColors(
    canvas: Color(0xFFF4F6F8),
    elevated: Color(0xFFFFFFFF),
    raised: Color(0xFFFFFFFF),
    soft: Color(0xFFEBEEF2),
    ink: Color(0xFF12141A),
    muted: Color(0xFF5C6570),
    border: Color(0xFFE1E5EB),
    overlay: Color(0x66000000),
    navBar: Color(0xFFFFFFFF),
    gridLine: Color(0xFF12141A),
    accentSoft: Color(0xFFFFF1E8),
    toastInfoBg: Color(0xFF12141A),
    toastInfoFg: Color(0xFFFFFFFF),
  );

  @override
  BandArColors copyWith({
    Color? canvas,
    Color? elevated,
    Color? soft,
    Color? ink,
    Color? muted,
    Color? border,
    Color? overlay,
    Color? navBar,
    Color? gridLine,
    Color? accentSoft,
    Color? raised,
    Color? toastInfoBg,
    Color? toastInfoFg,
  }) {
    return BandArColors(
      canvas: canvas ?? this.canvas,
      elevated: elevated ?? this.elevated,
      soft: soft ?? this.soft,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      border: border ?? this.border,
      overlay: overlay ?? this.overlay,
      navBar: navBar ?? this.navBar,
      gridLine: gridLine ?? this.gridLine,
      accentSoft: accentSoft ?? this.accentSoft,
      raised: raised ?? this.raised,
      toastInfoBg: toastInfoBg ?? this.toastInfoBg,
      toastInfoFg: toastInfoFg ?? this.toastInfoFg,
    );
  }

  @override
  BandArColors lerp(ThemeExtension<BandArColors>? other, double t) {
    if (other is! BandArColors) return this;
    return BandArColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      elevated: Color.lerp(elevated, other.elevated, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      border: Color.lerp(border, other.border, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      gridLine: Color.lerp(gridLine, other.gridLine, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      raised: Color.lerp(raised, other.raised, t)!,
      toastInfoBg: Color.lerp(toastInfoBg, other.toastInfoBg, t)!,
      toastInfoFg: Color.lerp(toastInfoFg, other.toastInfoFg, t)!,
    );
  }
}

extension BandArThemeX on BuildContext {
  BandArColors get bandar => AppColors.of(this);
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
