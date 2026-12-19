import 'package:flutter/material.dart';

class AppCategories {
  AppCategories._();

  /// Categories for personal (Home) expenses.
  static const homeList = [
    'Food',
    'Travel',
    'Shopping',
    'Bills',
    'Education',
    'Other',
  ];

  /// Separate categories for Work expenses.
  static const workList = [
    'Meetings',
    'Commute',
    'Supplies',
    'Equipment',
    'Training',
    'Other',
  ];

  /// Every category name used anywhere in the app.
  static const list = [
    'Food',
    'Travel',
    'Shopping',
    'Bills',
    'Education',
    'Meetings',
    'Commute',
    'Supplies',
    'Equipment',
    'Training',
    'Other',
  ];

  /// The categories to show for the selected type (Home or Work).
  static List<String> forType(String type) =>
      type == 'Work' ? workList : homeList;

  static const _icons = <String, IconData>{
    // Home
    'Food': Icons.restaurant_rounded,
    'Travel': Icons.flight_takeoff_rounded,
    'Shopping': Icons.shopping_bag_rounded,
    'Bills': Icons.receipt_long_rounded,
    'Education': Icons.school_rounded,
    // Work
    'Meetings': Icons.groups_rounded,
    'Commute': Icons.directions_car_rounded,
    'Supplies': Icons.inventory_2_rounded,
    'Equipment': Icons.computer_rounded,
    'Training': Icons.workspace_premium_rounded,
    // Shared / older entries
    'Work': Icons.work_rounded,
    'Other': Icons.category_rounded,
  };

  static IconData icon(String c) => _icons[c] ?? Icons.category_rounded;
}
