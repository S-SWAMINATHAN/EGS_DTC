import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const primary = Color(0xFF14532D);
  static const secondary = Color(0xFF10B981);
  static const statusGreen = Color(0xFF065F46);
  static const statusBackground = Color(0xFFECFDF5);
  static const statusBorder = Color(0xFFA7F3D0);
  static const warningAmber = Color(0xFFD97706);
  static const insight = secondary;
  static const background = Color(0xFFF4F7F5);
  static const surface = Color(0xFFFFFFFF);
  static const ink = primary;
  static const income = secondary;
  static const expense = primary;
  static const warning = secondary;
  static const textPrimary = primary;
  static const textSecondary = Color(0xFF475569);
  static const textSecondaryDark = Color(0xFFD1D5DB);
  static const border = Color(0xFFE2E8F0);

  static List<Color> chartColors(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark
      ? const [
          Color(0xFF22C55E),
          Color(0xFF86EFAC),
          Color(0xFFD1FAE5),
          Color(0xFF4ADE80),
          Color(0xFFA7F3D0),
          Color(0xFF16A34A),
        ]
      : [
          scheme.primary,
          scheme.secondary,
          scheme.tertiary,
          scheme.primaryContainer,
          scheme.secondaryContainer,
          scheme.tertiaryContainer,
        ];

  static bool isDark(BuildContext c) =>
      Theme.of(c).brightness == Brightness.dark;
  static Color textSecondaryOf(BuildContext c) =>
      isDark(c) ? textSecondaryDark : textSecondary;
  static Color borderOf(BuildContext c) =>
      Theme.of(c).colorScheme.outlineVariant;
  static Color surfaceOf(BuildContext c) => Theme.of(c).colorScheme.surface;
  static Color mutedOf(BuildContext c) =>
      isDark(c) ? Theme.of(c).colorScheme.surface : background;
}

extension AccentX on BuildContext {
  /// The theme accent used for actions and highlights.
  Color get accent => Theme.of(this).colorScheme.secondary;
}
