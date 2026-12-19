import 'package:alacena/screens/home/cubit/profile_cubit.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
import 'package:alacena/screens/nutrition/domain/calorie_calculator.dart';
import 'package:alacena/screens/nutrition/macro_calculator_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
    expect(find.textContaining('alimentos individuales'), findsNothing);
    expect(find.text('Beneficios'), findsOneWidget);
  });

  testWidgets('la pestaña de beneficios muestra el selector y sus alimentos',
      (tester) async {
    await tester.pumpWidget(_app(const NutritionScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Beneficios'));
    await tester.pump();

    expect(find.text('Elige qué quieres cuidar'), findsOneWidget);
    expect(find.text('Corazón'), findsWidgets);
    expect(find.text('Mejores fuentes'), findsOneWidget);
  });

  testWidgets('la pestaña de agua muestra la hidratación personalizada',
      (tester) async {
    await tester.pumpWidget(_app(const NutritionScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Agua'));
    await tester.pump();

    expect(find.text('Tu agua, calculada'), findsOneWidget);
    expect(find.text('Calcular mi agua'), findsOneWidget);
  });

  testWidgets('buscar un alimento muestra resultados', (tester) async {
    await tester.pumpWidget(_app(const NutritionScreen()));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(find.byType(TextField), 'pollo');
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

  _goalsTest();
}

void _goalsTest() {
  testWidgets('"Usar como mis metas" pasa el plan de déficit al perfil', (tester) async {
    final profile = ProfileCubit(repository: InMemoryProfileRepository());
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(BlocProvider.value(value: profile, child: const MacroCalculatorScreen())));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('Perder grasa'));
    await tester.pump();
    await tester.tap(find.text('Calcular mis macros'));
    await tester.pump();

    final expected = CalorieCalculator.calculate(const CalculatorInput(
      sex: Sex.male,
      age: 30,
      heightCm: 170,
      weightKg: 70,
      activity: ActivityLevel.moderate,
      goal: FitnessGoal.lose,
    ));
    await tester.tap(find.text('Usar como mis metas'));
    await tester.pump();
    final g = profile.state.settings.goals;
    expect(g.kcal, expected.kcal);
    expect(g.protein, expected.proteinG);
    expect(g.carbs, expected.carbsG);
    expect(g.fat, expected.fatG);
    expect(expected.kcal, lessThan(expected.tdee)); // es un déficit real
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await profile.close();
  });
}
