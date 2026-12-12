import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../capture/widgets/ui_kit.dart';
import 'alacena_logo.dart';
import 'google_sign_in_button.dart';
import 'google_sign_in_sheet.dart';
import 'register_screen.dart';

enum _Busy { none, google, email, guest }

/// Entrada a la app: correo y contraseña, crear cuenta e invitado.
///
/// El botón de Google solo aparece si se pasa [onGoogleSignIn] (Android/iOS) o
/// [googleButtonBuilder] (web) con OAuth real desde `AuthService`. Sin ellos
/// no hay botón: un selector local dejaba entrar con cualquier correo sin
/// verificarlo.
///
/// Las cuentas de correo son locales: viven en este dispositivo (así funciona
/// `AuthService` hoy) y no se sincronizan entre web y celular.
///
/// Dentro de [AuthGate] no hace falta [onLoggedIn]: el gate cambia solo de
/// pantalla cuando hay sesión.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLoggedIn,
    this.onGoogleSignIn,
    this.googleButtonBuilder,
  });

  final VoidCallback? onLoggedIn;
  final GoogleSignInHandler? onGoogleSignIn;

  /// Botón de Google dibujado por el propio SDK. Si se pasa, reemplaza al
  /// [GoogleSignInButton] de Alacena.
  ///
  /// En **web** es obligatorio: Google solo permite iniciar sesión desde su
  /// botón (`renderButton()` de `google_sign_in_web`) y avisa el resultado por
  /// `GoogleSignIn.instance.authenticationEvents`. `AuthService` guarda la
  /// sesión al recibir el evento y [AuthGate] cambia de pantalla solo.
  final WidgetBuilder? googleButtonBuilder;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  _Busy _busy = _Busy.none;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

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

  void _continueWithGoogle() {
    final handler = widget.onGoogleSignIn;
    if (handler == null) return;
    _run(
      _Busy.google,
      handler,
      fallbackError: 'No pudimos iniciar sesión con Google. Intenta de nuevo.',
    );
  }

  void _loginWithEmail() {
    FocusScope.of(context).unfocus();
    _run(
      _Busy.email,
      (auth) async {
        await auth.login(
          email: _emailController.text,
          password: _passwordController.text,
        );
        return true;
      },
      fallbackError: 'Algo salió mal. Intenta de nuevo.',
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

  Future<void> _openRegister() async {
    if (_busy != _Busy.none) return;
    setState(() => _error = null);
    // RegisterScreen guarda la sesión y hace pop(true). Dentro de AuthGate la
    // app aparece sola debajo; fuera de él se avisa con onLoggedIn.
    final onLoggedIn = widget.onLoggedIn;
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const RegisterScreen()),
    );
    if (created == true) onLoggedIn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final locked = _busy != _Busy.none;
    final sdkGoogleButton = widget.googleButtonBuilder;
    final hasGoogle = sdkGoogleButton != null || widget.onGoogleSignIn != null;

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
                      if (hasGoogle) ...[
                        if (sdkGoogleButton != null)
                          Center(
                            key: const Key('login-google-sdk'),
                            child: sdkGoogleButton(context),
                          )
                        else
                          GoogleSignInButton(
                            key: const Key('login-google'),
                            busy: _busy == _Busy.google,
                            onPressed: locked ? null : _continueWithGoogle,
                          ),
                        const SizedBox(height: 18),
                        const _OrDivider(),
                        const SizedBox(height: 18),
                      ],
                      AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextField(
                              key: const Key('login-email'),
                              controller: _emailController,
                              enabled: !locked,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              autofillHints: const [AutofillHints.email],
                              autocorrect: false,
                              decoration: alacenaInputDecoration(
                                label: 'Correo',
                                prefixIcon: const Icon(Icons.mail_outline),
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              key: const Key('login-password'),
                              controller: _passwordController,
                              enabled: !locked,
                              obscureText: _obscure,
                              textInputAction: TextInputAction.done,
                              autofillHints: const [AutofillHints.password],
                              onSubmitted: (_) => _loginWithEmail(),
                              decoration: alacenaInputDecoration(
                                label: 'Contraseña',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  tooltip: _obscure
                                      ? 'Mostrar contraseña'
                                      : 'Ocultar contraseña',
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 12),
                        InlineError(_error!),
                      ],
                      const SizedBox(height: 16),
                      PrimaryActionButton(
                        key: const Key('login-submit'),
                        label: 'Entrar',
                        busy: _busy == _Busy.email,
                        onPressed: locked ? null : _loginWithEmail,
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        key: const Key('login-register'),
                        onPressed: locked ? null : _openRegister,
                        child: const Text('¿No tienes cuenta? Crear cuenta'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                const _OrDivider(),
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

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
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
