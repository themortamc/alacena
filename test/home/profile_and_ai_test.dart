import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/profile_cubit.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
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
      expect(cubit.state.settings.goals.kcal, 800); // piso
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
    });
  });
}
