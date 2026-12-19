import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

/// Modo de tema elegido: sistema, claro u oscuro (se guarda en el dispositivo).
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final instance = ThemeController._();

  static const _key = 'alacena_theme_v1';

  /// 'system' | 'light' | 'dark'
  // Oscuro por defecto: el Diario está pensado con anillos de color sobre negro.
  String mode = 'dark';

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    mode = p.getString(_key) ?? 'dark';
    notifyListeners();
  }

  Future<void> set(String value) async {
    mode = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, value);
  }

  bool resolve(Brightness system) => switch (mode) {
    'dark' => true,
    'light' => false,
    _ => system == Brightness.dark,
  };

  /// Aplica el modo a [AppColors] y fuerza que se reconstruya todo el árbol
  /// (las pantallas `const` no se enterarían solas).
  static void apply(BuildContext context, bool dark) {
    if (AppColors.dark == dark) return;
    AppColors.dark = dark;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      void visit(Element e) {
        e.markNeedsBuild();
        e.visitChildren(visit);
      }

      (context as Element).visitChildren(visit);
    });
  }
}
