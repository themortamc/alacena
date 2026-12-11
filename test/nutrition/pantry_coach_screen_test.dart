import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/pantry_cubit.dart';
import 'package:alacena/screens/home/cubit/profile_cubit.dart';
import 'package:alacena/screens/home/data/pantry_repository.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
import 'package:alacena/screens/nutrition/data/nutrition_profile_store.dart';
import 'package:alacena/screens/nutrition/domain/calorie_calculator.dart';
import 'package:alacena/screens/nutrition/domain/nutrition_target.dart';
import 'package:alacena/screens/nutrition/pantry_coach_screen.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _today = DateTime(2026, 6, 15);

PantryItem _item(
  String name, {
  double quantity = 1,
  MeasureUnit unit = MeasureUnit.unit,
  int? expiresInDays,
}) {
  return PantryItem(
    id: 'test_$name',
    name: name,
    quantity: quantity,
    unit: unit,
    category: PantryCategory.other,
    source: PantrySource.manual,
    addedAt: _today,
    expiresAt: expiresInDays == null
        ? null
        : _today.add(Duration(days: expiresInDays)),
  );
}

NutritionTarget _plan() => const NutritionTarget(
      kcal: 2000,
      protein: 140,
      carbs: 210,
      fat: 65,
      goal: FitnessGoal.lose,
      sourceLabel: 'Tu plan guardado',
    );

Widget _app({
  required List<PantryItem> items,
  ProfileSettings profile = const ProfileSettings(),
  InMemoryNutritionProfileStore? store,
}) {
  final pantry = PantryCubit(repository: InMemoryPantryRepository(items));
  final profileCubit = ProfileCubit(
    repository: InMemoryProfileRepository(profile),
  );
  pantry.load();
  profileCubit.load();

  return MultiBlocProvider(
    providers: [
      BlocProvider<PantryCubit>.value(value: pantry),
      BlocProvider<ProfileCubit>.value(value: profileCubit),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: PantryCoachScreen(
        store: store ?? InMemoryNutritionProfileStore(target: _plan()),
        clock: () => _today,
      ),
    ),
  );
}

void main() {
  testWidgets('muestra despensa, plan y recomendaciones con nutrición', (tester) async {
    await tester.pumpWidget(_app(
      items: [
        _item('Pechuga de pollo', quantity: 500, unit: MeasureUnit.gram, expiresInDays: 2),
        _item('Espinaca', quantity: 250, unit: MeasureUnit.gram, expiresInDays: 1),
        _item('Lentejas', quantity: 500, unit: MeasureUnit.gram),
        _item('Aceite de oliva', quantity: 1, unit: MeasureUnit.liter),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Aprovecha tu despensa'), findsOneWidget);
    expect(find.text('Lo que tienes'), findsOneWidget);
    expect(find.text('Puedes comer esto'), findsOneWidget);
    expect(find.text('Menos recomendados, pero también buenos'), findsOneWidget);
    expect(find.textContaining('Pechuga de pollo'), findsWidgets);
    expect(find.textContaining('Porción sugerida'), findsWidgets);
    expect(find.text('Con medida'), findsWidgets);
    expect(find.text('2.000'), findsOneWidget);
  });

  testWidgets('muestra los filtros de dieta con su motivo', (tester) async {
    await tester.pumpWidget(_app(
      profile: const ProfileSettings(diet: DietType.vegan),
      items: [
        _item('Pechuga de pollo', quantity: 300, unit: MeasureUnit.gram),
      ],
    ));
    await tester.pumpAndSettle();

    expect(find.text('Fuera de tu plan'), findsOneWidget);
    expect(find.textContaining('No entra en tu dieta vegana'), findsOneWidget);
  });

  testWidgets('aplica y guarda la personalización en texto libre', (tester) async {
    final store = InMemoryNutritionProfileStore(target: _plan());
    await tester.pumpWidget(_app(
      store: store,
      items: [
        _item('Lentejas', quantity: 500, unit: MeasureUnit.gram),
      ],
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Tengo el pelo seco');
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(store.personalization, 'Tengo el pelo seco');
    expect(find.textContaining('Cabello'), findsWidgets);
  });

  testWidgets('invita a escanear cuando la despensa está vacía', (tester) async {
    await tester.pumpWidget(_app(items: const []));
    await tester.pumpAndSettle();

    expect(find.text('Tu despensa está vacía'), findsOneWidget);
    expect(find.text('Escanear despensa'), findsOneWidget);
    expect(find.text('Elegir del catálogo'), findsOneWidget);
  });
}
