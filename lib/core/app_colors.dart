import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const primary = Color(0xFF6C5CE7);
  static const primaryDark = Color(0xFF4834D4);
  static const secondary = Color(0xFF00B894);
  static const background = Color(0xFFF5F6FA);
  static const surface = Colors.white;
  static const ink = Color(0xFF1E1B3A);
  static const income = Color(0xFF16A34A);
  static const expense = Color(0xFFE5484D);
  static const warning = Color(0xFFF59E0B);
  static const textPrimary = Color(0xFF1E1B3A);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE8E8F0);

  static const heroGradient = LinearGradient(
    colors: [Color(0xFF6C5CE7), Color(0xFF4834D4), Color(0xFF341F97)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const categories = <String, Color>{
    'Food': Color(0xFFFF8A3D),
    'Travel': Color(0xFF0EA5E9),
    'Shopping': Color(0xFFEC4899),
    'Bills': Color(0xFF8B5CF6),
    'Education': Color(0xFF10B981),
    'Other': Color(0xFF64748B),
  };

  // Theme-aware helpers (work in both light and dark mode)
  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;
  static Color borderOf(BuildContext c) =>
      isDark(c) ? const Color(0xFF2E2B4A) : border;
  static Color surfaceOf(BuildContext c) => Theme.of(c).colorScheme.surface;
  static Color mutedOf(BuildContext c) =>
      isDark(c) ? const Color(0xFF2A2745) : background;

  /// Gradient built from the user's chosen accent colour.
  static LinearGradient heroOf(BuildContext c) {
    final p = Theme.of(c).colorScheme.primary;
    return LinearGradient(
      colors: [p, Color.lerp(p, Colors.black, 0.35)!],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  static Color forCategory(String c) => categories[c] ?? categories['Other']!;
}

extension AccentX on BuildContext {
  /// The accent colour currently chosen in Appearance settings.
  Color get accent => Theme.of(this).colorScheme.primary;
}