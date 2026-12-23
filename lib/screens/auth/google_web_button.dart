/// Botón oficial de Google para **web** (`renderButton()` del SDK).
///
/// En web Google no permite iniciar sesión desde un botón propio: solo desde
/// el suyo, y el resultado llega por `GoogleSignIn.instance.authenticationEvents`
/// (lo escucha `AuthService`). En Android/iOS [googleWebButtonBuilder] es
/// `null` y el login usa el `GoogleSignInButton` de Alacena con
/// `onGoogleSignIn`.
///
/// Uso en `main.dart`:
/// ```dart
/// AuthGate(
///   onGoogleSignIn: (auth) => auth.signInWithGoogle(),
///   googleButtonBuilder: googleWebButtonBuilder,
///   signedInBuilder: ...,
/// )
/// ```
///
/// Requiere que `GoogleSignIn.instance.initialize(...)` se haya llamado; hasta
/// entonces el SDK muestra un texto de espera en lugar del botón.
library;

export 'google_web_button_stub.dart'
    if (dart.library.js_interop) 'google_web_button_web.dart';
