import 'dart:math';

import '../../../models/models.dart';

/// Metas de definición a partir del cuerpo: basal (Mifflin-St Jeor) × cómo es
/// el día + lo que suma el entrenamiento.
/// Es el punto de partida: con dos semanas de datos lo corrige `AdaptiveTdee`.
abstract final class CalorieCalculator {
  /// kcal por kg y hora que suma entrenar en vez de estar sentado (1,4 MET).
  /// Fuerza, contando descansos: 3,5 MET (Compendium 2024, código 02054).
  static const strengthPerKgHour = 3.5 - 1.4;

  /// Del ejercicio aeróbico queda el 72 %: el resto el cuerpo lo compensa
  /// gastando menos en reposo (Careau 2021). En fuerza no se descuenta: lo
  /// tapa el gasto anaeróbico que esos 3,5 MET no miden.
  static const _kept = 0.72;

  /// Caminar "al trabajo o a clase": 4 MET (Compendium 2024, código 17270).
  static const walkingPerKgHour = (4 - 1.4) * _kept;

  /// Cardio o deporte: unos 7 MET.
  static const cardioPerKgHour = (7 - 1.4) * _kept;

  /// Pasos por minuto al caminar normal (100 ya es intensidad moderada).
  static const stepsPerMinute = 110;

  /// Pasos aproximados de una caminata.
  static int steps(int minutes) => (minutes * stepsPerMinute / 100).round() * 100;

  /// kcal que suma caminar [minutes] (0 si todavía no hay peso).
  static int walkingKcal(int minutes, double? kg) => (minutes / 60 * (kg ?? 0) * walkingPerKgHour).round();

  /// kcal por día que suma una actividad, promediadas en la semana.
  static int activityKcal(Training t, double kg, double perKgHour) => (t.hoursPerDay * kg * perKgHour).round();

  /// Lo que suma el entrenamiento por día. Las caminatas van aparte, en la
  /// meta de cada día.
  static int activeKcal(BodyProfile b, double kg) =>
      activityKcal(b.strength, kg, strengthPerKgHour) +
      activityKcal(b.cardio, kg, cardioPerKgHour);

  /// Gasto diario estimado.
  static int tdee(BodyProfile b, double kg) {
    final basal = 10 * kg + 6.25 * b.heightCm - 5 * b.age + (b.sex == Sex.male ? 5 : -161);
    return ((basal * b.movement.factor + activeKcal(b, kg)) / 10).round() * 10;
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
