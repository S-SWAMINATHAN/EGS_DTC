import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_spacing.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light([Color accent = AppColors.secondary]) =>
      _build(Brightness.light, accent);
  static ThemeData dark([Color accent = AppColors.secondary]) =>
      _build(Brightness.dark, accent);

  static ThemeData _build(Brightness brightness, Color accent) {
    final isDark = brightness == Brightness.dark;
    final primary = isDark ? const Color(0xFF22C55E) : AppColors.primary;
    final secondary = isDark ? const Color(0xFF86EFAC) : AppColors.secondary;
    final tertiary = isDark ? const Color(0xFFD1FAE5) : const Color(0xFF86A789);
    final bg = isDark ? const Color(0xFF121714) : AppColors.background;
    final surface = isDark ? const Color(0xFF1C2420) : AppColors.surface;
    final border = isDark ? const Color(0xFF3A4940) : AppColors.border;
    final ink = isDark ? const Color(0xFFF9FAFB) : AppColors.ink;
    final secondaryText = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondary;

    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: brightness,
          primary: primary,
          secondary: isDark ? secondary : accent,
          tertiary: tertiary,
          primaryContainer: isDark
              ? const Color(0xFF14532D)
              : const Color(0xFFDCFCE7),
          surface: surface,
          error: primary,
        ).copyWith(
          onPrimary: isDark ? const Color(0xFF121714) : Colors.white,
          onSecondary: isDark ? const Color(0xFF121714) : Colors.white,
          onPrimaryContainer: isDark
              ? const Color(0xFFF9FAFB)
              : const Color(0xFF14532D),
          onSurface: ink,
          onSurfaceVariant: secondaryText,
          outlineVariant: isDark ? null : border,
        );

    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      borderSide: BorderSide(color: border),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      textTheme: AppTextStyles.textTheme.copyWith(
        headlineSmall: AppTextStyles.headline.copyWith(color: ink),
        titleMedium: AppTextStyles.title.copyWith(color: ink),
        bodyMedium: AppTextStyles.body.copyWith(color: ink),
        bodySmall: AppTextStyles.caption.copyWith(color: secondaryText),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: isDark ? scheme.primary : scheme.secondary,
          selectedForegroundColor: isDark
              ? scheme.onPrimary
              : scheme.onSecondary,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        prefixIconColor: isDark ? null : scheme.secondary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.secondary, width: 2),
        ),
        errorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error),
        ),
        focusedErrorBorder: inputBorder.copyWith(
          borderSide: BorderSide(color: scheme.error, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(54),
          shape: shape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size.fromHeight(54),
          shape: shape,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
