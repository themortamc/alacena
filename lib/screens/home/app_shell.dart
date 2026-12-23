import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import 'cubit/profile_cubit.dart';
import 'diary/diary_screen.dart';
import 'home_widgets.dart';
import 'scan_launcher.dart';
import 'setup/setup_screen.dart';

/// Raíz de la app: la primera vez pide los datos del cuerpo; después, el
/// Diario con la cámara flotando abajo a la izquierda.
/// Perfil se abre desde el botón de arriba a la derecha.
class AppShell extends StatelessWidget {
  const AppShell({super.key});

  /// En PC el Diario no se estira: columna centrada.
  static const _contentMaxWidth = 760.0;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
          // El Scaffold va dentro de la columna para que en PC la cámara
          // quede junto al contenido y no en el borde de la ventana.
          child: BlocSelector<ProfileCubit, ProfileState, bool?>(
            // `null` mientras carga: así no parpadea la pantalla inicial.
            selector: (s) => s.loaded ? s.settings.setupDone : null,
            builder: (context, setupDone) => AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: Curves.easeOutCubic,
              child: switch (setupDone) {
                null => const SizedBox.expand(),
                false => const SetupScreen(),
                true => HomeWidgetsSync(
                    child: Scaffold(
                      backgroundColor: AppColors.background,
                      body: const DiaryScreen(),
                      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
                      floatingActionButton: CameraButton(onTap: () => showScanActions(context)),
                    ),
                  ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón redondo que abre la cámara.
class CameraButton extends StatelessWidget {
  const CameraButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Escanear',
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.9,
        child: Container(
          key: const Key('camera-button'),
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF3B82F6), AppColors.cameraAccent],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.cameraAccent.withValues(alpha: 0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(CupertinoIcons.camera_fill, color: Colors.white, size: 26),
        ),
      ),
    );
  }
}
