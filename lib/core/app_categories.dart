import 'package:flutter/material.dart';

class AppCategories {
  AppCategories._();

  static const list = [
    'Food',
    'Travel',
    'Shopping',
    'Bills',
    'Education',
    'Other',
  ];

  static const _icons = <String, IconData>{
    'Food': Icons.restaurant_rounded,
    'Travel': Icons.flight_takeoff_rounded,
    'Shopping': Icons.shopping_bag_rounded,
    'Bills': Icons.receipt_long_rounded,
    'Education': Icons.school_rounded,
    'Other': Icons.category_rounded,
  };

  static IconData icon(String c) => _icons[c] ?? Icons.category_rounded;
}
