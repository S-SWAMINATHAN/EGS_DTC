import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the profile picture (icon avatar or a small photo) per user.
class AvatarProvider extends ChangeNotifier {
  static const avatars = <(String, IconData)>[
    ('panda', Icons.pets_rounded),
    ('fox', Icons.cruelty_free_rounded),
    ('cat', Icons.face_rounded),
    ('dog', Icons.mood_rounded),
    ('lion', Icons.star_rounded),
    ('tiger', Icons.account_circle_rounded),
    ('monkey', Icons.person_rounded),
    ('unicorn', Icons.auto_awesome_rounded),
    ('rocket', Icons.rocket_launch_rounded),
    ('game', Icons.sports_esports_rounded),
    ('football', Icons.sports_soccer_rounded),
    ('flower', Icons.local_florist_rounded),
  ];
  static const _avatarIcons = <String, IconData>{
    'panda': Icons.pets_rounded,
    'fox': Icons.cruelty_free_rounded,
    'cat': Icons.face_rounded,
    'dog': Icons.mood_rounded,
    'lion': Icons.star_rounded,
    'tiger': Icons.account_circle_rounded,
    'monkey': Icons.person_rounded,
    'unicorn': Icons.auto_awesome_rounded,
    'rocket': Icons.rocket_launch_rounded,
    'game': Icons.sports_esports_rounded,
    'football': Icons.sports_soccer_rounded,
    'flower': Icons.local_florist_rounded,
  };
  static const _legacyAvatarIds = <String, String>{
    '\u{1F43C}': 'panda',
    '\u{1F98A}': 'fox',
    '\u{1F431}': 'cat',
    '\u{1F436}': 'dog',
    '\u{1F981}': 'lion',
    '\u{1F42F}': 'tiger',
    '\u{1F435}': 'monkey',
    '\u{1F984}': 'unicorn',
    '\u{1F680}': 'rocket',
    '\u{1F3AE}': 'game',
    '\u{26BD}': 'football',
    '\u{1F338}': 'flower',
  };

  static IconData iconForAvatar(String? avatar) =>
      _avatarIcons[avatar] ?? Icons.person_rounded;

  String _owner = '';
  String? _avatar;
  Uint8List? _photo;

  String? get avatar => _avatar;
  Uint8List? get photo => _photo;

  String _key(String owner) => 'avatar_$owner';

  /// Called when the logged-in user changes.
  void setUser(String? username) {
    final next = username ?? '';
    if (next == _owner) return;
    _owner = next;
    _avatar = null;
    _photo = null;
    if (next.isNotEmpty) _load();
  }

  Future<void> _load() async {
    final owner = _owner;
    final prefs = await SharedPreferences.getInstance();
    if (owner != _owner) return;
    final raw = prefs.getString(_key(owner));
    _avatar = null;
    _photo = null;
    if (raw != null) {
      if (raw.startsWith('emoji:')) {
        _avatar = _legacyAvatarIds[raw.substring(6)];
      } else if (raw.startsWith('avatar:')) {
        _avatar = raw.substring(7);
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

  Future<void> setAvatar(String avatar) async {
    _avatar = avatar;
    _photo = null;
    notifyListeners();
    await _save('avatar:$avatar');
  }

  Future<void> setPhoto(Uint8List bytes) async {
    _photo = bytes;
    _avatar = null;
    notifyListeners();
    await _save('photo:${base64Encode(bytes)}');
  }

  Future<void> reset() async {
    _avatar = null;
    _photo = null;
    notifyListeners();
    await _save(null);
  }
}
