import 'package:flutter/material.dart';

import '../models/entry.dart';

int streakOf(List<Entry> entries) {
  final days = entries
      .map((e) => DateTime(e.date.year, e.date.month, e.date.day))
      .toSet();
  final now = DateTime.now();
  var d = DateTime(now.year, now.month, now.day);
  if (!days.contains(d)) d = d.subtract(const Duration(days: 1));
  var n = 0;
  while (days.contains(d)) {
    n++;
    d = d.subtract(const Duration(days: 1));
  }
  return n;
}

List<(String, IconData, bool)> badgeList(
    List<Entry> entries,
    double budget,
    double monthSpent,
    ) {
  final streak = streakOf(entries);
  return [
    ('First entry', Icons.flag_rounded, entries.isNotEmpty),
    ('10 entries', Icons.library_add_check_rounded, entries.length >= 10),
    ('3-day streak', Icons.local_fire_department_rounded, streak >= 3),
    ('7-day streak', Icons.whatshot_rounded, streak >= 7),
    (
    'Budget hero',
    Icons.emoji_events_rounded,
    budget > 0 && monthSpent > 0 && monthSpent <= budget,
    ),
  ];
}