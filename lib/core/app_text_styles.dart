import 'package:flutter/material.dart';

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
  );

  static const TextStyle body = TextStyle(fontSize: 14);

  static const TextStyle caption = TextStyle(fontSize: 12);

  static const TextStyle amount = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );

  static const TextTheme textTheme = TextTheme(
    headlineSmall: headline,
    titleMedium: title,
    bodyMedium: body,
    bodySmall: caption,
  );
}
