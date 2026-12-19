import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter/widgets.dart' show CustomScrollView;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:alacena/main.dart';

// Despensa con lo justo para que "Tortilla de verduras" se pueda cocinar.
const _pantry = '['
    '{"id":"1","name":"Huevo","quantity":6,"unit":"unit","category":"dairy","source":"manual","addedAt":"2026-12-19T10:00:00"},'
    '{"id":"2","name":"Espinaca","quantity":250,"unit":"gram","category":"vegetables","source":"manual","addedAt":"2026-12-19T10:00:00"},'
    '{"id":"3","name":"Tomate","quantity":3,"unit":"unit","category":"vegetables","source":"manual","addedAt":"2026-12-19T10:00:00"},'
    '{"id":"4","name":"Cebolla","quantity":2,"unit":"unit","category":"vegetables","source":"manual","addedAt":"2026-12-19T10:00:00"},'
    '{"id":"5","name":"Sal","quantity":1,"unit":"kilogram","category":"condiments","source":"manual","addedAt":"2026-12-19T10:00:00"}'
    ']';

Future<void> _pumpAlacena(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'alacena_pantry_v1': _pantry});
  await tester.pumpWidget(const AlacenaApp());
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('La app arranca en Inicio con la despensa de ejemplo', (
    tester,
  ) async {
    await _pumpAlacena(tester);

    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('TU DESPENSA'), findsOneWidget);
    expect(find.text('¿Qué quieres cocinar?'), findsOneWidget);
  });

  testWidgets('Abrir el carrito no falla al interpolar estilos de navegación', (
    tester,
  ) async {
    await _pumpAlacena(tester);

    await tester.tap(find.bySemanticsLabel(RegExp('Lista de compras')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('Lista de compras'), findsWidgets);
  });

  testWidgets('Abrir una receta no falla al interpolar estilos de navegación', (
    tester,
  ) async {
    await _pumpAlacena(tester);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -250),
    );
    await tester.pumpAndSettle();
    final dish = find.text('Tortilla de verduras').first;
    await tester.tap(dish);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
    expect(find.text('Tortilla de verduras'), findsWidgets);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Sin sesión guardada la app abre directo en Inicio, sin login', (tester) async {
    await _pumpAlacena(tester);
    expect(find.text('TU DESPENSA'), findsOneWidget);
    expect(find.text('Cerrar sesión'), findsNothing);
  });

  testWidgets('Nutrición no es "Próximamente" y ya no hay pestaña Tips', (
    tester,
  ) async {
    await _pumpAlacena(tester);
    for (final tab in ['Nutrición']) {
      await tester.tap(find.text(tab).last);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Próximamente'), findsNothing);
    }
    expect(find.text('Tips'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Perfil: se carga la clave de Gemini', (
    tester,
  ) async {
    await _pumpAlacena(tester);
    await tester.tap(find.text('Perfil').last);
    await tester.pump(const Duration(seconds: 1));
    await tester.drag(find.byType(CustomScrollView).last, const Offset(0, -900));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clave de Gemini'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc123');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    final ex = tester.takeException();
    expect(ex, isNull);
    expect(find.text('Configurada'), findsOneWidget);
  });
}
