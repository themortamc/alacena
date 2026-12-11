import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../capture/widgets/ui_kit.dart';
import 'register_screen.dart';

enum _Busy { none, guest, email }

/// Entrada a la app: invitado en 1 clic, o correo y contraseña.
///
/// Dentro de [AuthGate] no hace falta [onLoggedIn]: el gate cambia solo de
/// pantalla cuando hay sesión.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.onLoggedIn});

  final VoidCallback? onLoggedIn;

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
    Future<void> Function(AuthService) action,
  ) async {
    if (_busy != _Busy.none) return;
    final auth = context.read<AuthService>();
    setState(() {
      _busy = kind;
      _error = null;
    });
    try {
      await action(auth);
      widget.onLoggedIn?.call();
    } on AuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Algo salió mal. Intenta de nuevo.');
    } finally {
      if (mounted) setState(() => _busy = _Busy.none);
    }
  }

  void _continueAsGuest() =>
      _run(_Busy.guest, (auth) => auth.continueAsGuest());

  void _login() {
    FocusScope.of(context).unfocus();
    _run(
      _Busy.email,
      (auth) => auth.login(
        email: _emailController.text,
        password: _passwordController.text,
      ),
    );
  }

  Future<void> _openRegister() async {
    final created = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => const RegisterScreen()));
    if (created == true) widget.onLoggedIn?.call();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final locked = _busy != _Busy.none;

    return GlassPage(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const StaggeredEntrance(index: 0, child: _Brand()),
                  const SizedBox(height: 32),
                  StaggeredEntrance(
                    index: 1,
                    child: PrimaryActionButton(
                      key: const Key('login-guest'),
                      label: 'Entrar como invitado',
                      icon: Icons.arrow_forward,
                      busy: _busy == _Busy.guest,
                      onPressed: locked ? null : _continueAsGuest,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sin registro. Tus datos quedan en este dispositivo.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      const Expanded(child: Divider(color: AppColors.border)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'o entra con tu correo',
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const Expanded(child: Divider(color: AppColors.border)),
                    ],
                  ),
                  const SizedBox(height: 20),
                  StaggeredEntrance(
                    index: 2,
                    child: AnneCard(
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
                            onSubmitted: (_) => _login(),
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
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            InlineError(_error!),
                          ],
                          const SizedBox(height: 16),
                          PrimaryActionButton(
                            key: const Key('login-submit'),
                            label: 'Entrar',
                            tonal: true,
                            busy: _busy == _Busy.email,
                            onPressed: locked ? null : _login,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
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
                        onPressed: locked ? null : _openRegister,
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

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            Icons.kitchen_outlined,
            color: Colors.white,
            size: 32,
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          child: Text(
            'Alacena',
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Planifica tus comidas con lo que ya tienes, sin desperdiciar.',
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
