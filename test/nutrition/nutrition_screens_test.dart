import 'package:alacena/screens/nutrition/macro_calculator_screen.dart';
import 'package:alacena/screens/nutrition/nutrition_screen.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget home) => MaterialApp(
      theme: AppTheme.light,
      home: home,
    );

void main() {
  testWidgets('la portada muestra buscador y calculadora', (tester) async {
    await tester.pumpWidget(_app(const NutritionScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Nutrición'), findsWidgets);
    expect(find.text('Calcula tus calorías'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('buscar un alimento muestra resultados', (tester) async {
    await tester.pumpWidget(_app(const NutritionScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField), 'pollo');
    await tester.pump();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
    await tester.pump();

    expect(find.textContaining('resultados'), findsOneWidget);
    expect(find.textContaining('Pollo'), findsWidgets);
  });

  testWidgets('la calculadora muestra un plan al enviar el formulario', (tester) async {
    await tester.pumpWidget(_app(const MacroCalculatorScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    // ensureVisible: no depende del ancho de pantalla (el alto del formulario cambia).
    final button = find.text('Calcular mis macros');
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();

    expect(find.text('Tu objetivo diario'), findsOneWidget);
    expect(find.text('Metabolismo basal'), findsOneWidget);
    expect(find.text('Gasto diario total'), findsOneWidget);
  });
}
