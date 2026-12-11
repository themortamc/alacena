import 'package:material_ui/material_ui.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../capture/widgets/ui_kit.dart';
import 'google_sign_in_button.dart';

/// Contrato inyectable para conectar Google Sign-In real desde `AuthService`.
///
/// Devuelve `true` cuando la sesión quedó iniciada en [auth], o `false` si la
/// persona canceló el selector de cuenta (en cuyo caso no se muestra error).
/// Lanza [AuthException] si falla la autenticación.
typedef GoogleSignInHandler = Future<bool> Function(AuthService auth);

/// Cuenta de ejemplo para el selector local temporal mientras se conecta OAuth.
class GoogleDemoAccount {
  const GoogleDemoAccount({required this.name, required this.email});

  final String name;
  final String email;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'G';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

const List<GoogleDemoAccount> kDefaultGoogleDemoAccounts = [
  GoogleDemoAccount(name: 'Anne Cruz', email: 'anne.alacena@gmail.com'),
  GoogleDemoAccount(name: 'Cocina Demo', email: 'demo.alacena@gmail.com'),
];

const String _kLocalGoogleCredential = 'alacena_google_local_v1';

/// Abre la hoja inferior para elegir (o escribir) una cuenta local de Google.
///
/// Devuelve `null` si la persona cierra la hoja sin elegir cuenta.
Future<GoogleDemoAccount?> pickLocalGoogleAccount(
  BuildContext context, {
  List<GoogleDemoAccount> accounts = kDefaultGoogleDemoAccounts,
}) {
  return showModalBottomSheet<GoogleDemoAccount>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 520),
    builder: (sheetContext) => _GoogleAccountPickerSheet(accounts: accounts),
  );
}

/// Persiste en [auth] la cuenta elegida del selector local temporal.
///
/// Usa únicamente los métodos públicos actuales de [AuthService] para guardar
/// la sesión de forma persistente en Web y Android sin salir de `screens/auth/`.
Future<void> signInLocalGoogleAccount(
  AuthService auth,
  GoogleDemoAccount account,
) async {
  try {
    await auth.register(
      name: account.name,
      email: account.email,
      password: _kLocalGoogleCredential,
    );
  } on AuthException catch (e) {
    if (!e.message.toLowerCase().contains('ya existe')) rethrow;
    await auth.login(
      email: account.email,
      password: _kLocalGoogleCredential,
    );
  }
}

/// Flujo local temporal de inicio de sesión con Google cuando aún no se inyecta
/// un [GoogleSignInHandler] con OAuth real.
Future<bool> showLocalGoogleSignInSheet(
  BuildContext context,
  AuthService auth, {
  List<GoogleDemoAccount> accounts = kDefaultGoogleDemoAccounts,
}) async {
  final selected = await pickLocalGoogleAccount(context, accounts: accounts);
  if (selected == null) return false;

  await signInLocalGoogleAccount(auth, selected);
  return true;
}

class _GoogleAccountPickerSheet extends StatefulWidget {
  const _GoogleAccountPickerSheet({required this.accounts});

  final List<GoogleDemoAccount> accounts;

  @override
  State<_GoogleAccountPickerSheet> createState() =>
      _GoogleAccountPickerSheetState();
}

class _GoogleAccountPickerSheetState extends State<_GoogleAccountPickerSheet> {
  bool _customMode = false;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _submitCustom() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    if (name.isEmpty) {
      setState(() => _error = 'Ingresa tu nombre.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Ingresa un correo de Google válido.');
      return;
    }
    Navigator.of(context).pop(GoogleDemoAccount(name: name, email: email));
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
                    const GoogleLogoMark(size: 22),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _customMode
                                ? 'Usar otra cuenta de Google'
                                : 'Elegir una cuenta',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Para continuar a Alacena',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: AppColors.border),
                const SizedBox(height: 12),
                if (!_customMode) ...[
                  for (final account in widget.accounts) ...[
                    _AccountTile(
                      key: Key('google-account-${account.email}'),
                      account: account,
                      onTap: () => Navigator.of(context).pop(account),
                    ),
                    const SizedBox(height: 8),
                  ],
                  InkWell(
                    key: const Key('google-use-other'),
                    borderRadius: BorderRadius.circular(kControlRadius),
                    onTap: () => setState(() {
                      _customMode = true;
                      _error = null;
                    }),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.person_add_alt_1_outlined,
                              size: 20,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Usar otra cuenta',
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  TextField(
                    key: const Key('google-custom-name'),
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    decoration: alacenaInputDecoration(
                      label: 'Nombre',
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('google-custom-email'),
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    onSubmitted: (_) => _submitCustom(),
                    decoration: alacenaInputDecoration(
                      label: 'Correo de Google',
                      hint: 'tu.nombre@gmail.com',
                      prefixIcon: const Icon(Icons.mail_outline),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    InlineError(_error!),
                  ],
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      TextButton(
                        onPressed: () => setState(() {
                          _customMode = false;
                          _error = null;
                        }),
                        child: const Text('Volver'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PrimaryActionButton(
                          key: const Key('google-custom-submit'),
                          label: 'Continuar',
                          onPressed: _submitCustom,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                Text(
                  'Acceso local temporal · listo para conectar Google OAuth desde el servicio.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textTertiary,
                    fontSize: 12,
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

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    super.key,
    required this.account,
    required this.onTap,
  });

  final GoogleDemoAccount account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(kControlRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(kControlRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kControlRadius),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                foregroundColor: AppColors.primary,
                child: Text(
                  account.initials,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      account.email,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
