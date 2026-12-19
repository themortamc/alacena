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
    this.eyebrow,
  });

  /// Si se indica, la pantalla usa el encabezado editorial (eyebrow naranja
  /// en mayúsculas + título display de 30 px) en lugar del título grande de
  /// iOS. Lo usa Inicio.
  final String? eyebrow;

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
            if (eyebrow != null) ...[
              SliverPersistentHeader(
                pinned: true,
                delegate: _StatusBarScrim(MediaQuery.paddingOf(context).top),
              ),
              SliverToBoxAdapter(
                child: _EditorialHeader(
                  eyebrow: eyebrow!,
                  title: title,
                  trailing: trailing,
                ),
              ),
            ] else
              CupertinoSliverNavigationBar(
                largeTitle: Text(title),
                previousPageTitle: previousPageTitle,
                trailing: trailing,
                stretch: true,
                backgroundColor: AppColors.background.withValues(alpha: 0.72),
                border: Border(
                  bottom: BorderSide(color: AppColors.divider, width: 0.5),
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

/// Encabezado editorial: "ALACENA" en naranja sobre el título de la pantalla.
class _EditorialHeader extends StatelessWidget {
  const _EditorialHeader({
    required this.eyebrow,
    required this.title,
    this.trailing,
  });

  final String eyebrow;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(eyebrow.toUpperCase(), style: AppType.eyebrow),
                const SizedBox(height: 4),
                Semantics(
                  header: true,
                  child: Text(title, style: AppType.display),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Franja fija bajo la barra de estado para que el contenido no se mezcle
/// con la hora y la batería al hacer scroll.
class _StatusBarScrim extends SliverPersistentHeaderDelegate {
  const _StatusBarScrim(this.height);

  final double height;

  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: AppColors.background.withValues(alpha: overlapsContent ? 0.92 : 0),
    );
  }

  @override
  bool shouldRebuild(_StatusBarScrim old) => old.height != height;
}

/// Botón de texto/ícono para la barra de navegación (estilo iOS).
class NavBarAction extends StatelessWidget {
  const NavBarAction({
    super.key,
    required this.icon,
    required this.onPressed,
    this.semanticLabel,
  });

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
