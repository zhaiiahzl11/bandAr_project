import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Motion and haptics for shared interactions.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 240);
  static const Duration slow = Duration(milliseconds: 300);
  static const Duration shimmer = Duration(milliseconds: 1200);
  static const Duration holdToConfirm = Duration(milliseconds: 1200);
  static const Duration toast = Duration(seconds: 4);
  static const Curve curve = Curves.easeOutCubic;
}

abstract final class AppHaptics {
  static Future<void> selection() => HapticFeedback.selectionClick();

  static Future<void> confirm() => HapticFeedback.mediumImpact();

  static Future<void> warning() => HapticFeedback.heavyImpact();
}
