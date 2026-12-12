import 'package:google_sign_in_web/web_only.dart' as gis;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';

/// Web: botón oficial de Google, en español y con forma de píldora.
// Nullable a propósito: mismo tipo que el stub (null fuera de web).
// ignore: unnecessary_nullable_for_final_variable_declarations
const WidgetBuilder? googleWebButtonBuilder = _buildGoogleWebButton;

Widget _buildGoogleWebButton(BuildContext context) => const _GoogleWebButton();

// Instancias fijas a propósito: el SDK usa el `hashCode` de la configuración
// como key, así que una configuración nueva en cada build recrearía el botón
// (parpadeo) cada vez que el login se redibuja.
final _lightConfig = _config(gis.GSIButtonTheme.outline);
final _darkConfig = _config(gis.GSIButtonTheme.filledBlack);

gis.GSIButtonConfiguration _config(gis.GSIButtonTheme theme) {
  return gis.GSIButtonConfiguration(
    type: gis.GSIButtonType.standard,
    theme: theme,
    size: gis.GSIButtonSize.large,
    text: gis.GSIButtonText.continueWith,
    shape: gis.GSIButtonShape.pill,
    logoAlignment: gis.GSIButtonLogoAlignment.center,
    minimumWidth: 280,
    locale: 'es',
  );
}

class _GoogleWebButton extends StatelessWidget {
  const _GoogleWebButton();

  // Alto del botón "large" de Google: el espacio no salta al aparecer.
  static const _height = 40.0;

  @override
  Widget build(BuildContext context) {
    final isDark =
        AppColors.dark || Theme.of(context).brightness == Brightness.dark;
    // initGoogle() devuelve siempre el mismo Future: no reinicia nada.
    return FutureBuilder<bool>(
      future: context.read<AuthService>().initGoogle(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(height: _height);
        }
        if (snapshot.data != true) {
          return Text(
            'Google no está disponible ahora.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          );
        }
        return gis.renderButton(
          configuration: isDark ? _darkConfig : _lightConfig,
        );
      },
    );
  }
}
