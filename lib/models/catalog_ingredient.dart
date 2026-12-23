import 'measure_unit.dart';
import 'pantry_category.dart';

/// Ingrediente del catálogo de chips tocables (para agregar rápido).
class CatalogIngredient {
  const CatalogIngredient({
    required this.name,
    required this.category,
    required this.emoji,
    this.defaultQuantity = 1,
    this.defaultUnit = MeasureUnit.unit,
    this.shelfLifeDays,
  });

  final String name;
  final PantryCategory category;
  final String emoji;
  final double defaultQuantity;
  final MeasureUnit defaultUnit;

  /// Vida útil típica, para sugerir fecha de vencimiento.
  final int? shelfLifeDays;
}
