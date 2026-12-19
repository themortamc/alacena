import 'ingredient_name.dart';
import 'measure_unit.dart';
import 'pantry_category.dart';

/// De dónde vino un insumo de la despensa.
enum PantrySource { catalog, photo, receipt, shoppingList, manual }

/// Un insumo que el usuario tiene en casa.
class PantryItem {
  const PantryItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    required this.source,
    required this.addedAt,
  });

  final String id;
  final String name;
  final double quantity;
  final MeasureUnit unit;
  final PantryCategory category;
  final PantrySource source;
  final DateTime addedAt;

  String get normalizedName => IngredientName.normalize(name);
  String get displayName => IngredientName.display(name);
  String get quantityLabel => unit.format(quantity);

  PantryItem copyWith({
    String? name,
    double? quantity,
    MeasureUnit? unit,
    PantryCategory? category,
    PantrySource? source,
  }) {
    return PantryItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      category: category ?? this.category,
      source: source ?? this.source,
      addedAt: addedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit.name,
        'category': category.name,
        'source': source.name,
        'addedAt': addedAt.toIso8601String(),
      };

  factory PantryItem.fromJson(Map<String, dynamic> json) {
    return PantryItem(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unit: MeasureUnit.fromName(json['unit'] as String?),
      category: PantryCategory.fromName(json['category'] as String?),
      source: PantrySource.values.firstWhere(
        (s) => s.name == json['source'],
        orElse: () => PantrySource.manual,
      ),
      addedAt: DateTime.tryParse(json['addedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
