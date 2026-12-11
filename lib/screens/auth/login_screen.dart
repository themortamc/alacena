import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../capture/widgets/ui_kit.dart';
import 'alacena_logo.dart';
import 'google_sign_in_button.dart';
import 'google_sign_in_sheet.dart';
import 'register_screen.dart';

enum _Busy { none, google, guest }

/// Entrada a la app: Google como acceso principal, invitado como salida rápida
/// y enlace discreto para iniciar sesión o registrarse con correo y contraseña.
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

  Future<void> _openEmailLogin() async {
    if (_busy != _Busy.none) return;
    final completed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (_) => const _EmailLoginSheet(),
    );
    if (completed == true && mounted) {
      widget.onLoggedIn?.call();
    }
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
                      const SizedBox(height: 8),
                      Text(
                        'Inicia sesión rápido con tu cuenta de Google.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (_error != null) ...[
                        const SizedBox(height: 16),
                        InlineError(_error!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 24),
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
                const SizedBox(height: 24),
                StaggeredEntrance(
                  index: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PrimaryActionButton(
                        key: const Key('login-guest'),
                        label: 'Entrar como invitado',
                        icon: Icons.arrow_forward,
                        tonal: true,
                        busy: _busy == _Busy.guest,
                        onPressed: locked ? null : _continueAsGuest,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Sin cuenta. Tus datos quedan en este dispositivo.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: TextButton(
                          key: const Key('login-email-toggle'),
                          onPressed: locked ? null : _openEmailLogin,
                          child: Text(
                            'Entrar con correo y contraseña',
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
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
        const AlacenaLogo(key: Key('login-logo'), height: 156),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            'Alacena',
            style: textTheme.headlineMedium?.copyWith(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Planifica · Aprovecha · Cuida',
          textAlign: TextAlign.center,
          style: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 10),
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

class _EmailLoginSheet extends StatefulWidget {
  const _EmailLoginSheet();

  @override
  State<_EmailLoginSheet> createState() => _EmailLoginSheetState();
}

class _EmailLoginSheetState extends State<_EmailLoginSheet> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscure = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthService>();
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
      navigator.pop(true);
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Algo salió mal. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openRegister() async {
    if (_busy) return;
    final navigator = Navigator.of(context);
    final created = await navigator.push<bool>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    if (created == true && mounted) {
      navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(
            top: BorderSide(color: AppColors.border),
            left: BorderSide(color: AppColors.border),
            right: BorderSide(color: AppColors.border),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: AutofillGroup(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Entrar con correo',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed:
                            _busy ? null : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('login-email'),
                    controller: _emailController,
                    enabled: !_busy,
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
                    enabled: !_busy,
                    obscureText: _obscure,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _login(),
                    decoration: alacenaInputDecoration(
                      label: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscure
                            ? 'Mostrar contraseña'
                            : 'Ocultar contraseña',
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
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
                    busy: _busy,
                    onPressed: _busy ? null : _login,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '¿No tienes cuenta?',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      TextButton(
                        key: const Key('login-open-register'),
                        onPressed: _busy ? null : _openRegister,
                        child: const Text('Crear cuenta'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
