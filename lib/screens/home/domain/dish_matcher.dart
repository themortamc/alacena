import '../../../models/models.dart';

/// Cruza los ingredientes de un plato con la despensa. Lógica pura y
/// determinista: no depende de IA ni de internet.
abstract final class DishMatcher {
  static DishAvailability evaluate(
    Dish dish,
    List<PantryItem> pantry, {
    required DateTime today,
  }) {
    return DishAvailability(
      dish: dish,
      items: [
        for (final req in dish.requirements) _evaluateOne(req, pantry, today),
      ],
    );
  }

  static IngredientAvailability _evaluateOne(
    DishRequirement req,
    List<PantryItem> pantry,
    DateTime today,
  ) {
    final matches = pantry
        .where((p) => IngredientName.sameIngredient(p.name, req.name))
        .toList();
    final fresh = matches.where((p) => !p.isExpired(today)).toList();

    if (fresh.isEmpty) {
      return IngredientAvailability(
        requirement: req,
        status: AvailabilityStatus.missing,
        missingQuantity: req.quantity,
        note: matches.isNotEmpty ? 'El que tienes está vencido' : null,
      );
    }

    final comparable = fresh.where((p) => p.unit.isCompatibleWith(req.unit)).toList();
    if (comparable.isEmpty) {
      // Unidades no comparables (ej. "1 paquete" vs "200 g"): basta con tenerlo.
      return IngredientAvailability(
        requirement: req,
        status: AvailabilityStatus.have,
        matchedItemName: fresh.first.displayName,
        availableLabel: fresh.first.quantityLabel,
      );
    }

    final available = comparable.fold<double>(
      0,
      (sum, p) => sum + p.unit.convert(p.quantity, req.unit),
    );
    final availableLabel = req.unit.format(available);

    if (available + 1e-9 >= req.quantity) {
      return IngredientAvailability(
        requirement: req,
        status: AvailabilityStatus.have,
        matchedItemName: comparable.first.displayName,
        availableLabel: availableLabel,
      );
    }
    return IngredientAvailability(
      requirement: req,
      status: AvailabilityStatus.low,
      matchedItemName: comparable.first.displayName,
      availableLabel: availableLabel,
      missingQuantity: req.quantity - available,
      note: 'Tienes $availableLabel de ${req.quantityLabel}',
    );
  }

  /// Ordena platos del catálogo por qué tan listos están para cocinar.
  static List<DishAvailability> rank(
    List<Dish> dishes,
    List<PantryItem> pantry, {
    required DateTime today,
  }) {
    final result = [
      for (final d in dishes) evaluate(d, pantry, today: today),
    ];
    result.sort((a, b) {
      final byReady = b.readiness.compareTo(a.readiness);
      if (byReady != 0) return byReady;
      return a.toBuy.length.compareTo(b.toBuy.length);
    });
    return result;
  }
}
