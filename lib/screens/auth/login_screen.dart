import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../capture/widgets/ui_kit.dart';
import 'alacena_logo.dart';
import 'google_sign_in_button.dart';
import 'google_sign_in_sheet.dart';

enum _Busy { none, google, guest }

/// Entrada a la app: Google como acceso principal e invitado como salida rápida.
///
/// Para conectar Google OAuth real desde `AuthService`, pasa [onGoogleSignIn].
/// Si se omite, se abre un selector local temporal que guarda la sesión con
/// `AuthService` para poder probar el flujo completo sin salir de `auth/`.
///
/// Dentro de [AuthGate] no hace falta [onLoggedIn]: el gate cambia solo de
/// pantalla cuando hay sesión.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLoggedIn,
    this.onGoogleSignIn,
  });

  final VoidCallback? onLoggedIn;
  final GoogleSignInHandler? onGoogleSignIn;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  _Busy _busy = _Busy.none;
  String? _error;

  Future<void> _run(
    _Busy kind,
    Future<bool> Function(AuthService) action, {
    required String fallbackError,
  }) async {
    if (_busy != _Busy.none) return;
    final auth = context.read<AuthService>();
    setState(() {
      _busy = kind;
      _error = null;
    });
    try {
      final completed = await action(auth);
      if (completed) {
        widget.onLoggedIn?.call();
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = fallbackError);
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  Future<void> _continueWithGoogle() async {
    if (_busy != _Busy.none) return;
    final handler = widget.onGoogleSignIn;
    if (handler != null) {
      await _run(
        _Busy.google,
        handler,
        fallbackError: 'No pudimos iniciar sesión con Google. Intenta de nuevo.',
      );
      return;
    }

    setState(() => _error = null);
    final selected = await pickLocalGoogleAccount(context);
    if (!mounted || selected == null) return;

    await _run(
      _Busy.google,
      (auth) async {
        await signInLocalGoogleAccount(auth, selected);
        return true;
      },
      fallbackError: 'No pudimos iniciar sesión con Google. Intenta de nuevo.',
    );
  }

  void _continueAsGuest() {
    _run(
      _Busy.guest,
      (auth) async {
        await auth.continueAsGuest();
        return true;
      },
      fallbackError: 'Algo salió mal. Intenta de nuevo.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final locked = _busy != _Busy.none;

    return GlassPage(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const StaggeredEntrance(index: 0, child: _Brand()),
                const SizedBox(height: 32),
                StaggeredEntrance(
                  index: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GoogleSignInButton(
                        key: const Key('login-google'),
                        busy: _busy == _Busy.google,
                        onPressed: locked ? null : _continueWithGoogle,
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        InlineError(_error!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        'o',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 18),
                StaggeredEntrance(
                  index: 2,
                  child: PrimaryActionButton(
                    key: const Key('login-guest'),
                    label: 'Entrar como invitado',
                    tonal: true,
                    busy: _busy == _Busy.guest,
                    onPressed: locked ? null : _continueAsGuest,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        const AlacenaLogo(key: Key('login-logo'), height: 204),
        const SizedBox(height: 14),
        Text(
          'Organiza tu despensa, cocina sin desperdicio y controla tu nutrición diaria.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
