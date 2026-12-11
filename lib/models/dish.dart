import 'dart:math' as math;

import 'measure_unit.dart';
import 'nutrition.dart';

/// Ingrediente que necesita un plato.
class DishRequirement {
  const DishRequirement({
    required this.name,
    required this.quantity,
    required this.unit,
    this.optional = false,
  });

  final String name;
  final double quantity;
  final MeasureUnit unit;

  /// Ingredientes opcionales no cuentan como faltantes "críticos".
  final bool optional;

  String get quantityLabel => unit.format(quantity);
}

/// Un plato con sus ingredientes (por las porciones indicadas).
class Dish {
  const Dish({
    required this.name,
    required this.emoji,
    required this.servings,
    required this.minutes,
    required this.requirements,
    required this.nutritionPerServing,
    this.aliases = const [],
  });

  final String name;
  final String emoji;
  final int servings;
  final int minutes;
  final List<DishRequirement> requirements;
  final Macros nutritionPerServing;

  /// Otros nombres con los que el usuario podría escribir el plato.
  final List<String> aliases;

  /// Mismo plato con los ingredientes escalados a [target] porciones.
  Dish scaledTo(int target) {
    if (target <= 0 || target == servings) return this;
    final factor = target / servings;
    return Dish(
      name: name,
      emoji: emoji,
      servings: target,
      minutes: minutes,
      aliases: aliases,
      nutritionPerServing: nutritionPerServing,
      requirements: [
        for (final r in requirements)
          DishRequirement(
            name: r.name,
            quantity: _round(r.quantity * factor, r.unit),
            unit: r.unit,
            optional: r.optional,
          ),
      ],
    );
  }

  static double _round(double q, MeasureUnit unit) => switch (unit) {
        // No existe "media cebolla" en la lista de compras: se redondea hacia arriba.
        MeasureUnit.unit || MeasureUnit.pack => math.max(1, q.ceilToDouble()),
        MeasureUnit.gram || MeasureUnit.milliliter => (q / 5).ceilToDouble() * 5,
        MeasureUnit.kilogram || MeasureUnit.liter => (q * 10).ceilToDouble() / 10,
      };
}

/// Estado de cada ingrediente del plato respecto a la despensa.
enum AvailabilityStatus { have, low, missing }

class IngredientAvailability {
  const IngredientAvailability({
    required this.requirement,
    required this.status,
    this.matchedItemName,
    this.availableLabel,
    this.missingQuantity,
    this.note,
  });

  final DishRequirement requirement;
  final AvailabilityStatus status;
  final String? matchedItemName;

  /// Cuánto tiene el usuario (ej. "1 unidad"), si aplica.
  final String? availableLabel;

  /// Cuánto falta comprar, en la unidad del requerimiento (si aplica).
  final double? missingQuantity;

  /// Explicación corta (ej. "Vencido", "Tienes 1 de 3").
  final String? note;
}

/// Resultado de "¿qué tengo y qué me falta?" para un plato.
class DishAvailability {
  const DishAvailability({required this.dish, required this.items});

  final Dish dish;
  final List<IngredientAvailability> items;

  List<IngredientAvailability> get have =>
      items.where((i) => i.status == AvailabilityStatus.have).toList();
  List<IngredientAvailability> get low =>
      items.where((i) => i.status == AvailabilityStatus.low).toList();
  List<IngredientAvailability> get missing =>
      items.where((i) => i.status == AvailabilityStatus.missing).toList();

  /// Lo que habría que comprar (faltantes + insuficientes, sin opcionales).
  List<IngredientAvailability> get toBuy => items
      .where((i) =>
          i.status != AvailabilityStatus.have && !i.requirement.optional)
      .toList();

  /// Porcentaje de ingredientes obligatorios que ya se tienen.
  double get readiness {
    final required = items.where((i) => !i.requirement.optional).toList();
    if (required.isEmpty) return 1;
    final ok =
        required.where((i) => i.status == AvailabilityStatus.have).length;
    return ok / required.length;
  }

  bool get canCookNow => toBuy.isEmpty;
}
