import 'calorie_calculator.dart';

/// Meta diaria que usa el recomendador de despensa.
///
/// Puede venir de la calculadora (con [goal]) o de las metas manuales del
/// Perfil (sin objetivo declarado). En ambos casos se usan los mismos filtros
/// numéricos: calorías, proteína, carbohidratos y grasa.
class NutritionTarget {
  const NutritionTarget({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sourceLabel,
    this.goal,
  });

  final int kcal;
  final int protein;
  final int carbs;
  final int fat;
  final String sourceLabel;
  final FitnessGoal? goal;

  bool get hasGoal => goal != null;

  String get goalLabel => switch (goal) {
        FitnessGoal.lose => 'Déficit para perder grasa',
        FitnessGoal.gain => 'Superávit para ganar músculo',
        FitnessGoal.maintain => 'Mantenimiento',
        null => 'Metas del Perfil',
      };

  String get shortGoalLabel => switch (goal) {
        FitnessGoal.lose => 'Perder grasa',
        FitnessGoal.gain => 'Ganar músculo',
        FitnessGoal.maintain => 'Mantener',
        null => 'Metas del Perfil',
      };

  factory NutritionTarget.fromPlan(MacroPlan plan) => NutritionTarget(
        kcal: plan.kcal,
        protein: plan.proteinG,
        carbs: plan.carbsG,
        fat: plan.fatG,
        goal: plan.goal,
        sourceLabel: 'Tu plan guardado',
      );

  factory NutritionTarget.fromGoals({
    required int kcal,
    required int protein,
    required int carbs,
    required int fat,
  }) =>
      NutritionTarget(
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        sourceLabel: 'Metas del Perfil',
      );
}
