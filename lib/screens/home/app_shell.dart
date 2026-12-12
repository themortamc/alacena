import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../../widgets/widgets.dart';
import 'coming_soon_screen.dart';
import 'home_screen.dart';
import 'profile/profile_screen.dart';
import 'scan_launcher.dart';

/// Raíz de navegación: 4 tabs con su propia pila (como iOS) + botón de cámara.
///
/// Las pantallas de otros módulos se conectan pasando sus builders; mientras
/// no existan se muestra "Próximamente".
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.nutritionBuilder,
    this.tipsBuilder,
    this.profileBuilder,
  });

  // Perfil lo implementa Natanael (lib/screens/home/profile/); el parámetro
  // queda por si más adelante se separa a otro módulo.

  final WidgetBuilder? nutritionBuilder;
  final WidgetBuilder? tipsBuilder;
  final WidgetBuilder? profileBuilder;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  final _navigatorKeys = List.generate(4, (_) => GlobalKey<NavigatorState>());

  static const _wideBreakpoint = 900.0;
  static const _contentMaxWidth = 760.0;

  static const _items = [
    GlassTabItem(label: 'Inicio', icon: CupertinoIcons.house, activeIcon: CupertinoIcons.house_fill),
    GlassTabItem(label: 'Nutrición', icon: CupertinoIcons.chart_pie, activeIcon: CupertinoIcons.chart_pie_fill),
    GlassTabItem(label: 'Tips', icon: CupertinoIcons.leaf_arrow_circlepath, activeIcon: CupertinoIcons.leaf_arrow_circlepath),
    GlassTabItem(label: 'Perfil', icon: CupertinoIcons.person_crop_circle, activeIcon: CupertinoIcons.person_crop_circle_fill),
  ];

  void _onTab(int i) {
    if (i == _index) {
      // Tocar el tab activo vuelve a su pantalla raíz (comportamiento iOS).
      _navigatorKeys[i].currentState?.popUntil((r) => r.isFirst);
      return;
    }
    setState(() => _index = i);
  }

  Widget _tab(int i, WidgetBuilder builder) {
    return CupertinoTabView(
      navigatorKey: _navigatorKeys[i],
      defaultTitle: _items[i].label,
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <WidgetBuilder>[
      (_) => const HomeScreen(),
      widget.nutritionBuilder ??
          (_) => const ComingSoonScreen(
                title: 'Nutrición',
                icon: CupertinoIcons.chart_pie,
                message: 'Aquí verás el detalle nutricional de tus platos: '
                    'calorías, macros y porciones.',
              ),
      widget.tipsBuilder ??
          (_) => const ComingSoonScreen(
                title: 'Tips',
                icon: CupertinoIcons.leaf_arrow_circlepath,
                message: 'Retos y consejos para aprovechar todo lo que '
                    'tienes y no desperdiciar comida.',
              ),
      widget.profileBuilder ?? (_) => const ProfileScreen(),
    ];

    return PopScope(
      // El botón "atrás" de Android primero cierra pantallas dentro del tab.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = _navigatorKeys[_index].currentState;
        if (nav != null && await nav.maybePop()) return;
        if (_index != 0) {
          setState(() => _index = 0);
        } else {
          await SystemNavigator.pop();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stack = IndexedStack(
            index: _index,
            children: [for (var i = 0; i < 4; i++) _tab(i, tabs[i])],
          );
          // PC / tablet horizontal: barra lateral y contenido en columna centrada.
          if (constraints.maxWidth >= _wideBreakpoint) {
            return Scaffold(
              backgroundColor: AppColors.background,
              body: Row(
                children: [
                  _SideNav(
                    items: _items,
                    currentIndex: _index,
                    onTap: _onTab,
                    onScan: () => showScanActions(context),
                  ),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: _contentMaxWidth),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.symmetric(
                              vertical: BorderSide(color: AppColors.border),
                            ),
                          ),
                          child: stack,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Scaffold(
            backgroundColor: AppColors.background,
            extendBody: true,
            body: stack,
            bottomNavigationBar: GlassTabBar(
              items: _items,
              currentIndex: _index,
              onTap: _onTab,
              onCameraTap: () => showScanActions(context),
            ),
          );
        },
      ),
    );
  }
}

/// Barra lateral para pantallas anchas (web en PC).
class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    required this.onScan,
  });

  final List<GlassTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 232,
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(8, 0, 8, 24),
            child: Text('Alacena', style: AppText.title),
          ),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Semantics(
                button: true,
                selected: i == currentIndex,
                label: items[i].label,
                child: Pressable(
                  onTap: () => onTap(i),
                  pressedScale: 0.99,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: i == currentIndex
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.card),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          i == currentIndex ? items[i].activeIcon : items[i].icon,
                          size: 22,
                          color: i == currentIndex ? AppColors.primary : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          items[i].label,
                          style: AppText.body.copyWith(
                            fontWeight: i == currentIndex ? FontWeight.w700 : FontWeight.w500,
                            color: i == currentIndex ? AppColors.primary : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          PillButton(
            label: 'Escanear',
            icon: CupertinoIcons.camera_fill,
            onPressed: onScan,
          ),
        ],
      ),
    );
  }
}
