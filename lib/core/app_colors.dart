import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const primary = Color(0xFF4F46E5);
  static const primaryDark = Color(0xFF3730A3);
  static const secondary = Color(0xFF14B8A6);
  static const background = Color(0xFFF6F7FB);
  static const surface = Colors.white;

  static const income = Color(0xFF16A34A);
  static const expense = Color(0xFFDC2626);
  static const warning = Color(0xFFF59E0B);

  static const textPrimary = Color(0xFF1F2937);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);

  static const categories = <String, Color>{
    'Food': Color(0xFFF97316),
    'Travel': Color(0xFF0EA5E9),
    'Shopping': Color(0xFFEC4899),
    'Bills': Color(0xFF8B5CF6),
    'Education': Color(0xFF10B981),
    'Other': Color(0xFF64748B),
  };

  static Color forCategory(String c) => categories[c] ?? categories['Other']!;
}
