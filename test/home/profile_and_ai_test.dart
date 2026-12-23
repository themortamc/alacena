import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/profile_cubit.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
import 'package:alacena/screens/home/domain/calorie_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Perfil', () {
    test('las metas cambian en pasos y respetan límites', () async {
      final cubit = ProfileCubit(repository: InMemoryProfileRepository());
      await cubit.load();
      final base = cubit.state.settings.goals.kcal;
      await cubit.stepGoal(MacroKind.kcal, 2);
      expect(cubit.state.settings.goals.kcal, base + 100);
      await cubit.stepGoal(MacroKind.kcal, -200);
      final g = cubit.state.settings.goals;
      expect(g.carbs, Macros.minCarbs); // piso: lo que suman los macros
      expect(g.kcal, g.balanced.kcal);
    });

    test('las calorías y los macros siempre cierran', () async {
      final cubit = ProfileCubit(repository: InMemoryProfileRepository());
      await cubit.load();
      Macros g() => cubit.state.settings.goals;
      final base = g();
      expect(base.balanced.kcal, base.kcal); // también los valores por defecto

      await cubit.stepGoal(MacroKind.fat, 1);
      expect((g().fat, g().kcal), (base.fat + 5, base.kcal + 45)); // 5 g × 9
      await cubit.stepGoal(MacroKind.protein, 1);
      expect(g().kcal, base.kcal + 65); // 5 g × 4
      await cubit.stepGoal(MacroKind.carbs, -1);
      expect(g().kcal, base.kcal + 45);

      final before = g();
      await cubit.stepGoal(MacroKind.kcal, -4);
      expect(g().kcal, before.kcal - 200);
      expect(g().carbs, before.carbs - 50); // solo se mueven los carbos
      expect((g().protein, g().fat), (before.protein, before.fat));
    });

    test('metas de definición según el cuerpo', () {
      BodyProfile body(Sex sex, DailyMovement m, {int age = 30, int cm = 180, Training walking = Training.none, Training strength = Training.none}) =>
          BodyProfile(sex: sex, age: age, heightCm: cm, movement: m, walking: walking, strength: strength);
      // Mifflin-St Jeor: 10×80 + 6,25×180 − 5×30 + 5 = 1780; × 1,40 = 2492.
      final b = body(Sex.male, DailyMovement.seated);
      expect(CalorieCalculator.tdee(b, 80), 2490);
      final g = CalorieCalculator.cutGoals(b, 80);
      expect(g.kcal, 1990); // −20 %
      expect(g.protein, 160); // 2 g por kg
      expect(CalorieCalculator.tdee(body(Sex.female, DailyMovement.seated), 80), 2260);

      // Fuerza 5 × 75 min: 6,25 h × 80 kg × 2,1 / 7 días = 150 por día.
      final gym = body(Sex.male, DailyMovement.seated, strength: const Training(5, 75));
      expect(CalorieCalculator.activeKcal(gym, 80), 150);
      expect(CalorieCalculator.tdee(gym, 80), 2640);
      // Dentro del error (±246) de la ecuación oficial de EE. UU. y Canadá
      // (2023) para un hombre "inactivo", que es donde cae: 1,48 × basal.
      expect(2640, closeTo(753.07 - 10.83 * 30 + 6.5 * 180 + 14.1 * 80, 246));

      // A la facultad 3 veces, 25 min de ida y 25 de vuelta: 150 min por semana.
      const walk = Training(3, 50);
      expect(CalorieCalculator.walkingSteps(walk), 2400);
      expect(CalorieCalculator.activeKcal(body(Sex.male, DailyMovement.seated, walking: walk), 80), 53);

      // Los datos del cuerpo se guardan y se leen iguales.
      final all = body(Sex.male, DailyMovement.some, walking: walk, strength: const Training(5, 75));
      expect(BodyProfile.fromJson(all.toJson())!.toJson(), all.toJson());
      expect(BodyProfile.fromJson({'sex': 'male'}), isNull);

      // Cualquier cuerpo que dejan elegir las ruedas da metas coherentes.
      for (final sex in Sex.values) {
        for (final a in DailyMovement.values) {
          for (final kg in [30.0, 45.0, 66.0, 120.0, 300.0]) {
            for (final (age, cm) in [(18, 230), (100, 120), (40, 170)]) {
              final body_ = body(sex, a, age: age, cm: cm);
              final m = CalorieCalculator.cutGoals(body_, kg);
              final why = '$sex $a $kg kg $age años $cm cm: ${m.compactLabel}';
              expect(m.kcal, lessThanOrEqualTo(CalorieCalculator.tdee(body_, kg)), reason: why);
              expect(m.protein, greaterThan(0), reason: why);
              expect(m.carbs, greaterThanOrEqualTo(Macros.minCarbs - 1), reason: why);
              expect((m.balanced.kcal - m.kcal).abs(), lessThanOrEqualTo(2), reason: why);
            }
          }
        }
      }
    });

    test('se guarda y se vuelve a leer', () async {
      final repo = InMemoryProfileRepository();
      final cubit = ProfileCubit(repository: repo);
      await cubit.load();
      await cubit.setKcalGoal(1800);
      final again = ProfileCubit(repository: repo);
      await again.load();
      expect(again.state.settings.goals.kcal, 1800);
      expect(again.state.settings.goals.protein, ProfileSettings.defaultGoals.protein);
    });

    test('un perfil viejo (comensales, dieta, agua fija) se lee sin romperse', () {
      final s = ProfileSettings.fromJson({
        'goals': {'kcal': 1900, 'protein': 150, 'carbs': 180, 'fat': 60},
        'householdSize': 2,
        'diet': 'vegan',
        'excludedIngredients': ['palta'],
        'hydrationGoalMl': 3000,
        'hydrationReminders': true,
      });
      expect(s.goals.kcal, 1900);
      expect(s.hydrationReminders, isTrue);
      expect(s.toJson().keys, isNot(contains('diet')));
      expect(s.setupDone, isFalse); // se le piden los datos una vez
    });
  });
}
