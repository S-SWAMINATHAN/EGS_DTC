import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  static const _modeKey = 'theme_mode';
  static const _accentKey = 'accent_index';
  static const _oldDarkKey = 'dark_mode';

  static const accents = <(String, Color)>[
    ('Violet', Color(0xFF6C5CE7)),
    ('Ocean', Color(0xFF0EA5E9)),
    ('Emerald', Color(0xFF10B981)),
    ('Sunset', Color(0xFFF97316)),
    ('Rose', Color(0xFFEC4899)),
    ('Indigo', Color(0xFF4F46E5)),
  ];

  ThemeMode _mode = ThemeMode.light;
  int _accent = 0;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;
  int get accentIndex => _accent;
  Color get accent => accents[_accent].$2;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final m = prefs.getInt(_modeKey);
    if (m != null && m >= 0 && m < ThemeMode.values.length) {
      _mode = ThemeMode.values[m];
    } else if (prefs.getBool(_oldDarkKey) == true) {
      _mode = ThemeMode.dark; // migrate the earlier dark-mode switch
    }
    final a = prefs.getInt(_accentKey);
    if (a != null && a >= 0 && a < accents.length) _accent = a;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_modeKey, mode.index);
  }

  Future<void> setAccent(int index) async {
    if (index < 0 || index >= accents.length) return;
    _accent = index;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_accentKey, index);
  }
}