import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/calorie_calculator.dart';
import '../domain/nutrition_target.dart';

/// Guarda el último plan de la calculadora.
abstract class NutritionProfileStore {
  /// Plan guardado por la calculadora, o `null` si aún no hay uno.
  Future<NutritionTarget?> loadTarget();

  Future<void> savePlan(MacroPlan plan);
}

class LocalNutritionProfileStore implements NutritionProfileStore {
  const LocalNutritionProfileStore();

  static const planKey = 'alacena_nutrition_plan_v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  @override
  Future<NutritionTarget?> loadTarget() async {
    final raw = (await _prefs).getString(planKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      final goalName = json['goal'] as String?;
      final goal = FitnessGoal.values.firstWhere(
        (g) => g.name == goalName,
        orElse: () => FitnessGoal.maintain,
      );
      final kcal = (json['kcal'] as num?)?.toInt() ?? 0;
      if (kcal <= 0) return null;
      return NutritionTarget(
        kcal: kcal,
        protein: (json['protein'] as num?)?.toInt() ?? 0,
        carbs: (json['carbs'] as num?)?.toInt() ?? 0,
        fat: (json['fat'] as num?)?.toInt() ?? 0,
        goal: goal,
        sourceLabel: 'Tu plan guardado',
      );
    } catch (_) {
      // Datos de una versión anterior: se ignora y se usan las metas del Perfil.
      return null;
    }
  }

  @override
  Future<void> savePlan(MacroPlan plan) async {
    await (await _prefs).setString(
      planKey,
      jsonEncode({
        'kcal': plan.kcal,
        'protein': plan.proteinG,
        'carbs': plan.carbsG,
        'fat': plan.fatG,
        'goal': plan.goal.name,
      }),
    );
  }
}

/// Implementación en memoria para pruebas y vistas previas.
class InMemoryNutritionProfileStore implements NutritionProfileStore {
  InMemoryNutritionProfileStore({this.target});

  NutritionTarget? target;

  @override
  Future<NutritionTarget?> loadTarget() async => target;

  @override
  Future<void> savePlan(MacroPlan plan) async {
    target = NutritionTarget.fromPlan(plan);
  }
}
