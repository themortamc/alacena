import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'service_models.dart';

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// ID de cliente OAuth "Aplicación web" del proyecto Alacena en Google Cloud.
///
/// Es público (va en el código de cualquier app web); el *secreto* del cliente
/// no se usa ni debe subirse al repo. En Android se usa como `serverClientId`;
/// Android además necesita su propio cliente con el paquete
/// `dev.deskathon.alacena` y el SHA-1 de cada máquina que compile el APK.
const googleWebClientId =
    '631193485035-ufv73rta6n2fsj2njcm1moi3pvdu1fte.apps.googleusercontent.com';

/// Cuenta de Google ya verificada por el SDK.
class GoogleAccountInfo {
  const GoogleAccountInfo({
    required this.id,
    required this.email,
    this.displayName,
  });

  final String id;
  final String email;
  final String? displayName;
}

/// Puente con el SDK de Google, inyectable en pruebas.
abstract class GoogleAuthClient {
  Future<void> initialize();

  /// Inicios de sesión que llegan solos (en web, desde el botón oficial).
  Stream<GoogleAccountInfo> get signIns;

  /// Abre el selector de cuentas (Android/iOS). `null` si la persona cancela.
  Future<GoogleAccountInfo?> authenticate();

  Future<void> signOut();
}

/// Implementación real con `google_sign_in` 7.x.
class SdkGoogleAuthClient implements GoogleAuthClient {
  const SdkGoogleAuthClient({this.webClientId = googleWebClientId});

  final String webClientId;

  GoogleSignIn get _sdk => GoogleSignIn.instance;

  @override
  Future<void> initialize() => _sdk.initialize(
        // Web pide el client ID directo; Android lo pide como serverClientId.
        clientId: kIsWeb ? webClientId : null,
        serverClientId: kIsWeb ? null : webClientId,
      );

  @override
  Stream<GoogleAccountInfo> get signIns => _sdk.authenticationEvents.expand(
        (event) => event is GoogleSignInAuthenticationEventSignIn
            ? [_info(event.user)]
            : const <GoogleAccountInfo>[],
      );

  @override
  Future<GoogleAccountInfo?> authenticate() async {
    if (!_sdk.supportsAuthenticate()) {
      throw const AuthException('Usa el botón de Google para entrar.');
    }
    try {
      return _info(await _sdk.authenticate());
    } on GoogleSignInException catch (e) {
      // Ojo: en Android un SHA-1 mal registrado también llega como "canceled".
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw AuthException(switch (e.code) {
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          'Google aún no está configurado para esta versión de la app.',
        _ => 'No pudimos entrar con Google. Intenta de nuevo.',
      });
    }
  }

  @override
  Future<void> signOut() => _sdk.signOut();

  static GoogleAccountInfo _info(GoogleSignInAccount user) => GoogleAccountInfo(
        id: user.id,
        email: user.email,
        displayName: user.displayName,
      );
}

/// Autenticación local persistente (Web + Android) con modo invitado en 1 clic
/// y Google Sign-In.
class AuthService extends ChangeNotifier {
  /// En pruebas: `AuthService(google: FakeGoogle())`.
  AuthService({this._google = const SdkGoogleAuthClient()});

  static const _sessionKey = 'alacena_auth_session_v1';
  static const _usersKey = 'alacena_auth_users_v1';
  static const _googleIdPrefix = 'g_';

  final GoogleAuthClient _google;
  Future<bool>? _googleReady;
  StreamSubscription<GoogleAccountInfo>? _googleSignIns;

  UserSession? _currentUser;
  bool _isLoading = false;

  UserSession? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isGuest => _currentUser?.isGuest ?? false;
  bool get isLoading => _isLoading;

  /// `true` si la sesión actual entró con Google.
  bool get isGoogleUser =>
      _currentUser?.id.startsWith(_googleIdPrefix) ?? false;

  /// Prepara Google una sola vez (las llamadas siguientes reutilizan el mismo
  /// resultado). Nunca lanza: si falla, devuelve `false` y la app sigue con
  /// correo e invitado.
  Future<bool> initGoogle() => _googleReady ??= _initGoogle();

  Future<bool> _initGoogle() async {
    try {
      await _google.initialize();
      _googleSignIns = _google.signIns.listen(
        (account) {
          // En Android el SDK también emite el evento de signInWithGoogle().
          if (_currentUser?.id == '$_googleIdPrefix${account.id}') return;
          unawaited(_saveGoogleAccount(account).catchError((Object _) {}));
        },
        onError: (Object _) {},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Android/iOS: abre el selector de cuentas de Google y guarda la sesión.
  ///
  /// Devuelve `false` si la persona cancela. En web no se usa: allí el botón
  /// oficial (`googleWebButtonBuilder`) avisa por [GoogleAuthClient.signIns].
  Future<bool> signInWithGoogle() async {
    if (!await initGoogle()) {
      throw const AuthException(
        'Google no está disponible ahora. Entra con correo o como invitado.',
      );
    }
    _isLoading = true;
    notifyListeners();
    try {
      final account = await _google.authenticate();
      if (account == null) return false;
      await _saveGoogleAccount(account);
      return true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _saveGoogleAccount(GoogleAccountInfo account) async {
    final email = account.email.trim().toLowerCase();
    final name = account.displayName?.trim() ?? '';
    final prefs = await SharedPreferences.getInstance();
    await _saveSession(
      prefs,
      UserSession(
        id: '$_googleIdPrefix${account.id}',
        name: name.isNotEmpty ? name : email.split('@').first,
        email: email,
      ),
    );
    notifyListeners();
  }

  Future<void> restoreSession() async {
    // Google carga en segundo plano: no retrasa el arranque. El botón web y
    // signInWithGoogle() esperan a initGoogle() por su cuenta.
    unawaited(initGoogle());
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
    final wasGoogle = isGoogleUser;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
    _currentUser = null;
    notifyListeners();
    // Para que la próxima vez Google vuelva a preguntar qué cuenta usar.
    if (wasGoogle && await initGoogle()) {
      try {
        await _google.signOut();
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _googleSignIns?.cancel();
    super.dispose();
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
