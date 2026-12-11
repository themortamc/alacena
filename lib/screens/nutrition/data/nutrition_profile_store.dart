import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/calorie_calculator.dart';
import '../domain/nutrition_target.dart';

/// Guarda el plan de la calculadora y las notas de personalización del módulo
/// de nutrición.
///
/// Vive dentro del módulo para no modificar `ProfileSettings` (compartido con
/// Inicio/Perfil). La despensa y el perfil se siguen leyendo de sus cubits.
abstract class NutritionProfileStore {
  /// Plan guardado por la calculadora, o `null` si aún no hay uno.
  Future<NutritionTarget?> loadTarget();

  Future<void> savePlan(MacroPlan plan);

  /// Texto libre del usuario, por ejemplo "tengo el pelo seco".
  Future<String> loadPersonalization();

  Future<void> savePersonalization(String notes);
}

class LocalNutritionProfileStore implements NutritionProfileStore {
  const LocalNutritionProfileStore();

  static const planKey = 'alacena_nutrition_plan_v1';
  static const personalizationKey = 'alacena_nutrition_notes_v1';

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

  @override
  Future<String> loadPersonalization() async =>
      (await _prefs).getString(personalizationKey) ?? '';

  @override
  Future<void> savePersonalization(String notes) async {
    await (await _prefs).setString(personalizationKey, notes.trim());
  }
}

/// Implementación en memoria para pruebas y vistas previas.
class InMemoryNutritionProfileStore implements NutritionProfileStore {
  InMemoryNutritionProfileStore({
    this.target,
    this.personalization = '',
  });

  NutritionTarget? target;
  String personalization;

  @override
  Future<NutritionTarget?> loadTarget() async => target;

  @override
  Future<void> savePlan(MacroPlan plan) async {
    target = NutritionTarget.fromPlan(plan);
  }

  @override
  Future<String> loadPersonalization() async => personalization;

  @override
  Future<void> savePersonalization(String notes) async {
    personalization = notes.trim();
  }
}
