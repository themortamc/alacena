/// Calculadora de calorías y macros basada en Mifflin-St Jeor.
///
/// 1. Estima la tasa metabólica basal (BMR).
/// 2. La multiplica por el nivel de actividad para obtener el gasto diario
///    total (TDEE).
/// 3. Aplica un ajuste según el objetivo (déficit, mantenimiento o superávit).
/// 4. Reparte las calorías en proteína, carbohidratos y grasa con criterios
///    profesionales (g/kg de peso y porcentaje de grasa mínima).
library;

enum Sex {
  male('Hombre'),
  female('Mujer');

  const Sex(this.label);
  final String label;
}

enum ActivityLevel {
  sedentary('Sedentario', 'Trabajo de escritorio, poco movimiento', 1.2),
  light('Ligero', '1–2 entrenamientos por semana', 1.375),
  moderate('Moderado', '3–4 entrenamientos por semana', 1.55),
  high('Alto', '5–6 entrenamientos por semana', 1.725),
  athlete('Atleta', 'Entrenamiento diario o trabajo físico', 1.9);

  const ActivityLevel(this.label, this.description, this.factor);

  final String label;
  final String description;
  final double factor;
}

enum FitnessGoal {
  lose('Perder grasa', 'Déficit de ~20 %', 2.0, 0.27),
  maintain('Mantener', 'Calorías de mantenimiento', 1.6, 0.30),
  gain('Ganar músculo', 'Superávit de ~12 %', 1.8, 0.30);

  const FitnessGoal(this.label, this.description, this.proteinPerKg, this.fatCalorieShare);

  final String label;
  final String description;
  final double proteinPerKg;
  final double fatCalorieShare;
}

/// Datos que captura el formulario.
class CalculatorInput {
  const CalculatorInput({
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.activity,
    required this.goal,
  });

  final Sex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final ActivityLevel activity;
  final FitnessGoal goal;

  CalculatorInput copyWith({
    Sex? sex,
    int? age,
    double? heightCm,
    double? weightKg,
    ActivityLevel? activity,
    FitnessGoal? goal,
  }) {
    return CalculatorInput(
      sex: sex ?? this.sex,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      activity: activity ?? this.activity,
      goal: goal ?? this.goal,
    );
  }
}

/// Resultado listo para mostrar en tarjetas.
class MacroPlan {
  const MacroPlan({
    required this.bmr,
    required this.tdee,
    required this.targetKcal,
    required this.kcal,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
    required this.activity,
    required this.goal,
  });

  final int bmr;
  final int tdee;
  final int targetKcal;
  final int kcal;
  final int proteinG;
  final int carbsG;
  final int fatG;
  final ActivityLevel activity;
  final FitnessGoal goal;

  int get proteinPct => kcal == 0 ? 0 : (proteinG * 4 / kcal * 100).round();
  int get carbsPct => kcal == 0 ? 0 : (carbsG * 4 / kcal * 100).round();
  int get fatPct => kcal == 0 ? 0 : (fatG * 9 / kcal * 100).round();
  int get adjustment => targetKcal - tdee;
}

abstract final class CalorieCalculator {
  /// Mifflin-St Jeor con ajuste por objetivo y reparto de macros.
  ///
  /// Se aplican suelos de seguridad (1.200 kcal en mujeres, 1.500 en hombres)
  /// y un mínimo de grasa de 0,6 g/kg para no comprometer hormonas ni
  /// absorción de vitaminas.
  static MacroPlan calculate(CalculatorInput raw) {
    final input = CalculatorInput(
      sex: raw.sex,
      age: raw.age.clamp(14, 100),
      heightCm: raw.heightCm.clamp(120, 230),
      weightKg: raw.weightKg.clamp(35, 300),
      activity: raw.activity,
      goal: raw.goal,
    );

    final bmr = 10 * input.weightKg +
        6.25 * input.heightCm -
        5 * input.age +
        (input.sex == Sex.male ? 5 : -161);
    final tdee = bmr * input.activity.factor;

    final rawAdjustment = switch (input.goal) {
      FitnessGoal.lose => -tdee * 0.20,
      FitnessGoal.maintain => 0.0,
      FitnessGoal.gain => tdee * 0.12,
    };
    final safetyFloor = input.sex == Sex.male ? 1500.0 : 1200.0;
    final targetKcal = (tdee + rawAdjustment).clamp(safetyFloor, tdee * 1.35);

    final minFatKcal = input.weightKg * 0.6 * 9;
    final maxProteinKcal = targetKcal - minFatKcal - 50 * 4;
    var proteinG = input.weightKg * input.goal.proteinPerKg;
    if (proteinG * 4 > maxProteinKcal) {
      proteinG = maxProteinKcal / 4;
    }
    proteinG = proteinG.clamp(40.0, 260.0);

    var fatG = targetKcal * input.goal.fatCalorieShare / 9;
    final minFatG = input.weightKg * 0.6;
    if (fatG < minFatG) fatG = minFatG;

    var carbsG = (targetKcal - proteinG * 4 - fatG * 9) / 4;
    if (carbsG < 50) {
      carbsG = 50;
      final remaining = targetKcal - proteinG * 4 - carbsG * 4;
      fatG = (remaining / 9).clamp(minFatG, 500);
    }

    final protein = proteinG.round();
    final carbs = carbsG.round();
    final fat = fatG.round();
    final kcal = protein * 4 + carbs * 4 + fat * 9;

    return MacroPlan(
      bmr: bmr.round(),
      tdee: tdee.round(),
      targetKcal: targetKcal.round(),
      kcal: kcal,
      proteinG: protein,
      carbsG: carbs,
      fatG: fat,
      activity: input.activity,
      goal: input.goal,
    );
  }
}
