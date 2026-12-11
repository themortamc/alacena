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
                emoji: '🥗',
                message: 'Aquí verás el detalle nutricional de tus platos: '
                    'calorías, macros y porciones.',
              ),
      widget.tipsBuilder ??
          (_) => const ComingSoonScreen(
                title: 'Tips',
                emoji: '♻️',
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
      child: Scaffold(
        backgroundColor: AppColors.background,
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: [for (var i = 0; i < 4; i++) _tab(i, tabs[i])],
        ),
        bottomNavigationBar: GlassTabBar(
          items: _items,
          currentIndex: _index,
          onTap: _onTab,
          onCameraTap: () => showScanActions(context),
        ),
      ),
    );
  }
}
