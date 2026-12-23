/// Calorías y macronutrientes (gramos).
class Macros {
  const Macros({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  static const zero = Macros(kcal: 0, protein: 0, carbs: 0, fat: 0);

  final int kcal;
  final int protein;
  final int carbs;
  final int fat;

  /// Piso de carbohidratos al repartir las calorías de una meta.
  static const minCarbs = 50;

  /// Gramos de carbohidratos que completan [kcal] (4 kcal por gramo de
  /// proteína o carbohidrato, 9 por gramo de grasa).
  static int carbsFor(int kcal, int protein, int fat) => ((kcal - protein * 4 - fat * 9) / 4).round();

  /// Estos gramos con las calorías que suman.
  Macros get balanced => Macros(kcal: protein * 4 + carbs * 4 + fat * 9, protein: protein, carbs: carbs, fat: fat);

  /// La misma meta con [extra] kcal más, en carbohidratos.
  Macros plusCarbs(int extra) =>
      Macros(kcal: kcal + extra, protein: protein, carbs: carbs + (extra / 4).round(), fat: fat);

  Macros operator +(Macros o) => Macros(
        kcal: kcal + o.kcal,
        protein: protein + o.protein,
        carbs: carbs + o.carbs,
        fat: fat + o.fat,
      );

  /// Formato compacto: "520 kcal · P 32 · C 48 · F 18".
  String get compactLabel => '$kcal kcal · P $protein · C $carbs · F $fat';
}

/// Metas diarias del usuario.
class DailyGoals {
  const DailyGoals({required this.target});

  final Macros target;
}

enum MealType {
  breakfast('Desayuno', '☀️'),
  lunch('Almuerzo', '🍽️'),
  snack('Snack', '🍎'),
  dinner('Cena', '🌙');

  const MealType(this.label, this.emoji);

  final String label;
  final String emoji;

  /// Tipo de comida probable según la hora.
  static MealType forTime(DateTime t) => switch (t.hour) {
        < 11 => breakfast,
        < 16 => lunch,
        < 19 => snack,
        _ => dinner,
      };
}

/// Una comida registrada en el día.
class MealEntry {
  const MealEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.emoji,
    required this.eatenAt,
    required this.macros,
    this.detail,
  });

  final String id;
  final String name;
  final MealType type;
  final String emoji;
  final DateTime eatenAt;
  final Macros macros;

  /// Descripción y alimentos detectados, para analizar los datos después.
  final String? detail;
}
