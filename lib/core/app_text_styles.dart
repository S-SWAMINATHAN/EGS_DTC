import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTextStyles {
  AppTextStyles._();

  static const TextStyle headline = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    color: Color(0xFF64748B),
  );

  static const TextStyle body = TextStyle(fontSize: 14);

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    color: Color(0xFF64748B),
  );

  // Used on solid primary-color headers, so it is white.
  static const TextStyle amount = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w800,
    color: Colors.white,
  );

  static const TextTheme textTheme = TextTheme(
    headlineSmall: headline,
    titleMedium: title,
    bodyMedium: body,
    bodySmall: caption,
  );

  static TextStyle subtitleOf(BuildContext context) =>
      subtitle.copyWith(color: AppColors.textSecondaryOf(context));

  static TextStyle captionOf(BuildContext context) =>
      caption.copyWith(color: AppColors.textSecondaryOf(context));
}
