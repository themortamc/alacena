import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'service_models.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Autenticación local persistente (Web + Android) con modo invitado en 1 clic.
class AuthService extends ChangeNotifier {
  static const _sessionKey = 'alacena_auth_session_v1';
  static const _usersKey = 'alacena_auth_users_v1';

  UserSession? _currentUser;
  bool _isLoading = false;

  UserSession? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;
  bool get isLoading => _isLoading;

  Future<void> restoreSession() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _currentUser = UserSession.fromJson(decoded);
        }
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserSession> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();
    if (cleanName.isEmpty) {
      throw const AuthException('Ingresa tu nombre.');
    }
    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw const AuthException('Ingresa un correo válido.');
    }
    if (password.length < 6) {
      throw const AuthException('La contraseña debe tener al menos 6 caracteres.');
    }

    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final users = _readUsersMap(prefs);
      if (users.containsKey(cleanEmail)) {
        throw const AuthException('Ya existe una cuenta con ese correo.');
      }

      final id = 'u_${DateTime.now().millisecondsSinceEpoch}';
      users[cleanEmail] = {
        'id': id,
        'name': cleanName,
        'email': cleanEmail,
        'passwordHash': _hashPassword(cleanEmail, password),
      };
      await prefs.setString(_usersKey, jsonEncode(users));

      final session = UserSession(id: id, name: cleanName, email: cleanEmail);
      await _saveSession(prefs, session);
      return session;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserSession> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || password.isEmpty) {
      throw const AuthException('Completa correo y contraseña.');
    }

    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final users = _readUsersMap(prefs);
      final record = users[cleanEmail];
      if (record is! Map<String, dynamic>) {
        throw const AuthException('No encontramos una cuenta con ese correo.');
      }

      final expected = record['passwordHash'] as String? ?? '';
      if (_hashPassword(cleanEmail, password) != expected) {
        throw const AuthException('Contraseña incorrecta.');
      }

      final session = UserSession(
        id: record['id'] as String? ?? cleanEmail,
        name: record['name'] as String? ?? 'Usuario',
        email: cleanEmail,
      );
      await _saveSession(prefs, session);
      return session;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserSession> continueAsGuest() async {
    _isLoading = true;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      const session = UserSession(
        id: 'guest',
        name: 'Invitado',
        email: '',
        isGuest: true,
      );
      await _saveSession(prefs, session);
      return session;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentUser = null;
    notifyListeners();
  }

  Map<String, dynamic> _readUsersMap(SharedPreferences prefs) {
    final raw = prefs.getString(_usersKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic>
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  Future<void> _saveSession(SharedPreferences prefs, UserSession session) async {
    _currentUser = session;
    await prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  String _hashPassword(String email, String password) {
    final bytes = utf8.encode('alacena::$email::$password');
    var h1 = 0x811c9dc5;
    var h2 = 0x9e3779b9;
    for (final b in bytes) {
      h1 ^= b;
      h1 = (h1 * 0x01000193) & 0xffffffff;
      h2 = ((h2 << 5) + h2 + b) & 0xffffffff;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }
}
