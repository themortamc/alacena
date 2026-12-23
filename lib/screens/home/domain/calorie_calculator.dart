import 'dart:math';

import '../../../models/models.dart';

/// Metas de definición a partir del cuerpo (Mifflin-St Jeor × actividad).
/// Es el punto de partida: con dos semanas de datos lo corrige `AdaptiveTdee`.
abstract final class CalorieCalculator {
  /// Gasto diario estimado.
  static int tdee(BodyProfile b, double kg) {
    final basal = 10 * kg + 6.25 * b.heightCm - 5 * b.age + (b.sex == Sex.male ? 5 : -161);
    return (basal * b.activity.factor / 10).round() * 10;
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
