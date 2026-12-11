import 'package:flutter/widgets.dart' show CustomScrollView;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:alacena/main.dart';

Future<void> _pumpAlacena(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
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
    expect(find.text('Tu despensa'), findsOneWidget);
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
}
