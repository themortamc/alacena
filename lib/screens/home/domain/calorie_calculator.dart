import 'dart:math';

import '../../../models/models.dart';

/// Metas de definición a partir del cuerpo: basal (Mifflin-St Jeor) × cómo es
/// el día + lo que suma el entrenamiento.
/// Es el punto de partida: con dos semanas de datos lo corrige `AdaptiveTdee`.
abstract final class CalorieCalculator {
  /// kcal por kg y hora que suma entrenar en vez de estar sentado (1,4 MET).
  /// Fuerza, contando descansos: 3,5 MET (Compendium 2024, código 02054).
  static const strengthPerKgHour = 3.5 - 1.4;

  /// Cardio o deporte: unos 7 MET, menos el 28 % que el cuerpo compensa
  /// gastando menos el resto del día (Careau 2021). En fuerza no se descuenta:
  /// lo tapa el gasto anaeróbico que esos 3,5 MET no miden.
  static const cardioPerKgHour = (7 - 1.4) * 0.72;

  /// Lo que suma el entrenamiento, promediado por día.
  static int trainingKcal(BodyProfile b, double kg) =>
      (kg * (b.strength.hoursPerDay * strengthPerKgHour + b.cardio.hoursPerDay * cardioPerKgHour)).round();

  /// Gasto diario estimado.
  static int tdee(BodyProfile b, double kg) {
    final basal = 10 * kg + 6.25 * b.heightCm - 5 * b.age + (b.sex == Sex.male ? 5 : -161);
    return ((basal * b.movement.factor + trainingKcal(b, kg)) / 10).round() * 10;
  }

  /// 20 % menos que el gasto, 2 g de proteína por kg, 27 % de grasa (mínimo
  /// 0,6 g por kg) y el resto en carbohidratos.
  static Macros cutGoals(BodyProfile b, double kg) {
    final spent = tdee(b, kg);
    // Piso de seguridad, salvo que la persona gaste menos que eso.
    final floor = min(b.sex == Sex.male ? 1500 : 1200, spent);
    final kcal = max((spent * 0.8 / 10).round() * 10, floor);
    final fat = max(kcal * 0.27 / 9, kg * 0.6).round();
    final protein = min(kg * 2, (kcal - fat * 9 - Macros.minCarbs * 4) / 4).round();
    return Macros(kcal: kcal, protein: protein, carbs: Macros.carbsFor(kcal, protein, fat), fat: fat);
  }
}
