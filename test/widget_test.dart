import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter/widgets.dart' show CustomScrollView;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:alacena/main.dart';

Future<void> _pumpAlacena(WidgetTester tester) async {
  // Sesión de invitado ya guardada: la app arranca directo en Inicio.
  SharedPreferences.setMockInitialValues({
    'alacena_auth_session_v1':
        '{"id":"guest","name":"Invitado","email":"","isGuest":true}',
  });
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

  testWidgets('Sin sesión la app muestra el login', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AlacenaApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.text('TU DESPENSA'), findsNothing);
  });

  testWidgets('Las pestañas Nutrición y Tips ya no son "Próximamente"', (
    tester,
  ) async {
    await _pumpAlacena(tester);
    for (final tab in ['Nutrición', 'Tips']) {
      await tester.tap(find.text(tab).last);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Próximamente'), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Perfil: se carga la clave de Gemini y se puede cerrar sesión', (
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

    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    // Confirmación antes de salir.
    await tester.tap(find.text('Cerrar sesión').last);
    await tester.pumpAndSettle();
    expect(find.text('TU DESPENSA'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
