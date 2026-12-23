import '../../services/services.dart';

/// Contrato inyectable para conectar Google Sign-In real desde `AuthService`.
///
/// Devuelve `true` cuando la sesión quedó iniciada en [auth], o `false` si la
/// persona canceló el selector de cuenta (en cuyo caso no se muestra error).
/// Lanza [AuthException] si falla la autenticación.
///
/// Mientras nadie lo inyecte en `AuthGate(onGoogleSignIn: ...)`, el login no
/// muestra el botón de Google: no hay selector local ni cuentas de ejemplo,
/// porque dejaban entrar con cualquier correo sin verificarlo.
typedef GoogleSignInHandler = Future<bool> Function(AuthService auth);
