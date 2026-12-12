/// Agua diaria personalizada con una fórmula de referencia.
///
/// Base: 35 ml por kg de peso en adultos de 18–64 años y 30 ml/kg desde los
/// 65 (referencia EFSA de ingesta de agua). Se suma el agua que se pierde al
/// entrenar (≈500 ml por hora, ACSM) y un 10 % en clima caluroso.
library;

class HydrationInput {
  const HydrationInput({
    required this.weightKg,
    required this.age,
    required this.exerciseMinutes,
    required this.hotClimate,
  });

  final double weightKg;
  final int age;

  /// Minutos de ejercicio al día (0–180).
  final int exerciseMinutes;
  final bool hotClimate;

  Map<String, dynamic> toJson() => {
        'weightKg': weightKg,
        'age': age,
        'exerciseMinutes': exerciseMinutes,
        'hotClimate': hotClimate,
      };

  factory HydrationInput.fromJson(Map<String, dynamic> json) => HydrationInput(
        weightKg: (json['weightKg'] as num?)?.toDouble() ?? 70,
        age: (json['age'] as num?)?.toInt() ?? 30,
        exerciseMinutes:
            (json['exerciseMinutes'] as num?)?.toInt().clamp(0, 180) ?? 0,
        hotClimate: json['hotClimate'] as bool? ?? false,
      );
}

class HydrationPlan {
  const HydrationPlan({
    required this.input,
    required this.baseMl,
    required this.exerciseMl,
    required this.climateMl,
    required this.totalMl,
  });

  final HydrationInput input;
  final int baseMl;
  final int exerciseMl;
  final int climateMl;
  final int totalMl;

  int get glasses => (totalMl / 250).round();

  String get weightLabel => input.weightKg % 1 == 0
      ? input.weightKg.toStringAsFixed(0)
      : input.weightKg.toStringAsFixed(1);
}

abstract final class HydrationCalculator {
  static const glassMl = 250;

  static HydrationPlan calculate(HydrationInput raw) {
    final weight = raw.weightKg.clamp(30.0, 250.0);
    final age = raw.age.clamp(14, 100);

    final mlPerKg = age >= 65 ? 30.0 : 35.0;
    final base = weight * mlPerKg;
    final exercise = raw.exerciseMinutes.clamp(0, 240) * (500 / 60);
    final climate = raw.hotClimate ? base * 0.10 : 0.0;
    final total = (base + exercise + climate).clamp(1500.0, 5000.0);

    return HydrationPlan(
      input: HydrationInput(
        weightKg: weight,
        age: age,
        exerciseMinutes: raw.exerciseMinutes.clamp(0, 240),
        hotClimate: raw.hotClimate,
      ),
      baseMl: base.round(),
      exerciseMl: exercise.round(),
      climateMl: climate.round(),
      totalMl: total.round(),
    );
  }
}
