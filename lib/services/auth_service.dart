import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Demo-only auth. Replace with a real backend for production.
class AuthService extends ChangeNotifier {
  AuthService();

  static const demoEmail = 'demo@mobileshop.com';
  static const demoPassword = 'demo123';

  bool _loggedIn = false;
  bool get isLoggedIn => _loggedIn;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _loggedIn = prefs.getBool(_kLoggedInKey) ?? false;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    final trimmed = email.trim().toLowerCase();
    if (trimmed == demoEmail.toLowerCase() && password == demoPassword) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kLoggedInKey, true);
      _loggedIn = true;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kLoggedInKey, false);
    _loggedIn = false;
    notifyListeners();
  }
}

const _kLoggedInKey = 'ms_logged_in';
