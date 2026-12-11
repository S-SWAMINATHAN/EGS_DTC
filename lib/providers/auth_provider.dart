import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthProvider extends ChangeNotifier {
  static const _usersKey = 'users';
  static const _sessionKey = 'session_user';

  bool _loading = true;
  String? _currentUser;

  bool get loading => _loading;
  String? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _currentUser = prefs.getString(_sessionKey);
    _loading = false;
    notifyListeners();
  }

  String _hash(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  Map<String, String> _readUsers(SharedPreferences prefs) {
    final raw = prefs.getString(_usersKey);
    if (raw == null) return {};
    return Map<String, String>.from(jsonDecode(raw) as Map);
  }

  /// Returns null on success, or an error message.
  Future<String?> register(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _readUsers(prefs);
    final name = username.trim().toLowerCase();
    if (users.containsKey(name)) return 'Username already exists';
    users[name] = _hash(password);
    await prefs.setString(_usersKey, jsonEncode(users));
    await prefs.setString(_sessionKey, name);
    _currentUser = name;
    notifyListeners();
    return null;
  }

  Future<String?> login(String username, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final users = _readUsers(prefs);
    final name = username.trim().toLowerCase();
    if (!users.containsKey(name)) return 'No account found for this username';
    if (users[name] != _hash(password)) return 'Incorrect password';
    await prefs.setString(_sessionKey, name);
    _currentUser = name;
    notifyListeners();
    return null;
  }

  /// Returns null on success, or an error message.
  Future<String?> changePassword(String oldPassword, String newPassword) async {
    final user = _currentUser;
    if (user == null) return 'You are not logged in';
    final prefs = await SharedPreferences.getInstance();
    final users = _readUsers(prefs);
    if (users[user] != _hash(oldPassword)) {
      return 'Current password is incorrect';
    }
    users[user] = _hash(newPassword);
    await prefs.setString(_usersKey, jsonEncode(users));
    return null;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentUser = null;
    notifyListeners();
  }
}