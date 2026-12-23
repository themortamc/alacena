import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter/widgets.dart' show CustomScrollView, Key, Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:alacena/main.dart';

Future<void> _pumpAlacena(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues(prefs);
  await tester.pumpWidget(const AlacenaApp());
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('Una sola pantalla: el Diario con la cámara flotante, sin pestañas ni botones verdes', (tester) async {
    await _pumpAlacena(tester);
    expect(find.text('Anillos de hoy'), findsOneWidget);
    expect(find.byKey(const Key('camera-button')), findsOneWidget);
    // Abajo a la izquierda de la columna (760 px centrados en 800).
    expect(tester.getTopLeft(find.byKey(const Key('camera-button'))).dx, closeTo(20 + 16, 0.01));
    for (final gone in ['Inicio', 'Restaurantes', 'Nutrición', 'Tips', 'TU DESPENSA', 'Cerrar sesión', 'Gasto real', 'Foto del plato', 'Buscar alimento']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
  });

  testWidgets('Perfil se abre desde el Diario, sin Cocina, y la meta de agua sale del peso', (tester) async {
    await _pumpAlacena(tester, {'alacena_weights_v1': '{"2026-12-01":78.5}'});
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsWidgets);
    for (final gone in ['Cocina', 'Cocino para', 'Dieta', 'Ingredientes que evito', 'Modo preciso']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    await tester.scrollUntilVisible(find.text('2750 ml'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('2750 ml'), findsOneWidget); // 35 ml × 78,5 kg
    expect(find.textContaining('78,5 kg'), findsWidgets);
    expect(find.text('Gasto real'), findsWidgets); // el cálculo vive en Perfil
    await tester.pump(const Duration(seconds: 2)); // animaciones de entrada
  });

  testWidgets('Perfil: se carga la clave de Gemini', (tester) async {
    await _pumpAlacena(tester);
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -900));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clave de Gemini'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc123');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Configurada'), findsOneWidget);
  });
}
