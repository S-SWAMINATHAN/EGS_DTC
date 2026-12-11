import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the profile picture (emoji avatar or a small photo) per user.
class AvatarProvider extends ChangeNotifier {
  static const emojis = [
    '🐼', '🦊', '🐱', '🐶', '🦁', '🐯',
    '🐵', '🦄', '🚀', '🎮', '⚽', '🌸',
  ];

  String _owner = '';
  String? _emoji;
  Uint8List? _photo;

  String? get emoji => _emoji;
  Uint8List? get photo => _photo;

  String _key(String owner) => 'avatar_$owner';

  /// Called when the logged-in user changes.
  void setUser(String? username) {
    final next = username ?? '';
    if (next == _owner) return;
    _owner = next;
    _emoji = null;
    _photo = null;
    if (next.isNotEmpty) _load();
  }

  Future<void> _load() async {
    final owner = _owner;
    final prefs = await SharedPreferences.getInstance();
    if (owner != _owner) return;
    final raw = prefs.getString(_key(owner));
    _emoji = null;
    _photo = null;
    if (raw != null) {
      if (raw.startsWith('emoji:')) {
        _emoji = raw.substring(6);
      } else if (raw.startsWith('photo:')) {
        try {
          _photo = base64Decode(raw.substring(6));
        } catch (_) {}
      }
    }
    notifyListeners();
  }

  Future<void> _save(String? value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value == null) {
      await prefs.remove(_key(_owner));
    } else {
      await prefs.setString(_key(_owner), value);
    }
  }

  Future<void> setEmoji(String emoji) async {
    _emoji = emoji;
    _photo = null;
    notifyListeners();
    await _save('emoji:$emoji');
  }

  Future<void> setPhoto(Uint8List bytes) async {
    _photo = bytes;
    _emoji = null;
    notifyListeners();
    await _save('photo:${base64Encode(bytes)}');
  }

  Future<void> reset() async {
    _emoji = null;
    _photo = null;
    notifyListeners();
    await _save(null);
  }
}