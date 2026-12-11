import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'glass_background.dart';

/// Pantalla con barra de navegación estilo iOS: título grande que se
/// contrae al hacer scroll, fondo con blur, rebote, "deslizar para volver"
/// y transición animada del título entre pantallas (CupertinoPageRoute).
///
/// Reemplaza al AppBar genérico de Material en toda la app.
class AppleScaffold extends StatelessWidget {
  const AppleScaffold({
    super.key,
    required this.title,
    required this.slivers,
    this.trailing,
    this.previousPageTitle,
    this.onRefresh,
    this.bottomSpacing = 32,
    this.bottomBar,
  });

  final String title;
  final List<Widget> slivers;
  final Widget? trailing;
  final String? previousPageTitle;
  final Future<void> Function()? onRefresh;

  /// Espacio extra al final (la altura de la barra de tabs ya viene en
  /// MediaQuery.padding gracias a `extendBody` del AppShell).
  final double bottomSpacing;

  /// Barra fija inferior opcional (ej. botón de acción principal).
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: GlassBackground(
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: Text(title),
              previousPageTitle: previousPageTitle,
              trailing: trailing,
              stretch: true,
              backgroundColor: AppColors.background.withValues(alpha: 0.72),
              border: const Border(
                bottom: BorderSide(color: Color(0x1F000000), width: 0.5),
              ),
            ),
            if (onRefresh != null)
              CupertinoSliverRefreshControl(onRefresh: onRefresh),
            ...slivers,
            SliverToBoxAdapter(
              child: SizedBox(
                height: bottomSpacing + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: bottomBar,
    );
  }
}

/// Botón de texto/ícono para la barra de navegación (estilo iOS).
class NavBarAction extends StatelessWidget {
  const NavBarAction({super.key, required this.icon, required this.onPressed, this.semanticLabel});

  final IconData icon;
  final VoidCallback onPressed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: CupertinoButton(
        padding: EdgeInsets.zero,
        minimumSize: const Size(44, 44),
        onPressed: onPressed,
        child: Icon(icon, size: 24, color: AppColors.primary),
      ),
    );
  }
}
