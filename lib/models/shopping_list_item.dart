import 'measure_unit.dart';
import 'pantry_category.dart';

/// Ítem de la lista de compras (normalmente un faltante de un plato).
class ShoppingListItem {
  const ShoppingListItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.category,
    this.forDish,
    this.bought = false,
  });

  final String id;
  final String name;
  final double quantity;
  final MeasureUnit unit;
  final PantryCategory category;

  /// Plato que originó este faltante (para mostrar contexto).
  final String? forDish;
  final bool bought;

  String get quantityLabel => unit.format(quantity);

  ShoppingListItem copyWith({double? quantity, bool? bought}) =>
      ShoppingListItem(
        id: id,
        name: name,
        quantity: quantity ?? this.quantity,
        unit: unit,
        category: category,
        forDish: forDish,
        bought: bought ?? this.bought,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unit': unit.name,
        'category': category.name,
        if (forDish != null) 'forDish': forDish,
        'bought': bought,
      };

  factory ShoppingListItem.fromJson(Map<String, dynamic> json) =>
      ShoppingListItem(
        id: json['id'] as String,
        name: json['name'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: MeasureUnit.fromName(json['unit'] as String?),
        category: PantryCategory.fromName(json['category'] as String?),
        forDish: json['forDish'] as String?,
        bought: json['bought'] as bool? ?? false,
      );
}
