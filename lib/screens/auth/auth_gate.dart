import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import 'google_sign_in_sheet.dart';
import 'login_screen.dart';

/// Decide qué mostrar al abrir la app:
/// - mientras lee la sesión guardada → indicador de carga;
/// - con sesión (Google o invitado) → [signedInBuilder] (la app de Natanael);
/// - sin sesión → [LoginScreen].
///
/// Al cerrar sesión (`AuthService.logout()`) vuelve solo al login.
/// Google real:
/// - Android/iOS: pasa [onGoogleSignIn] (llama a `authenticate()` del SDK).
/// - Web: pasa [googleButtonBuilder] = `googleWebButtonBuilder` (botón oficial,
///   `null` fuera de web); cuando `AuthService` guarda la sesión, este gate
///   muestra la app solo.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.signedInBuilder,
    this.onGoogleSignIn,
    this.googleButtonBuilder,
  });

  final WidgetBuilder signedInBuilder;
  final GoogleSignInHandler? onGoogleSignIn;
  final WidgetBuilder? googleButtonBuilder;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  bool _restored = false;

  @override
  void initState() {
    super.initState();
    // Después del primer frame para no notificar durante el build.
    WidgetsBinding.instance.addPostFrameCallback((_) => _restore());
  }

  Future<void> _restore() async {
    if (!mounted) return;
    final auth = context.read<AuthService>();
    try {
      await auth.restoreSession();
    } catch (_) {
      // Sesión corrupta: se trata como "sin sesión" y se muestra el login.
    }
    if (mounted) setState(() => _restored = true);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!_restored) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primary,
            semanticsLabel: 'Cargando',
          ),
        ),
      );
    }
    if (auth.isAuthenticated) return widget.signedInBuilder(context);
    return LoginScreen(
      onGoogleSignIn: widget.onGoogleSignIn,
      googleButtonBuilder: widget.googleButtonBuilder,
    );
  }
}
