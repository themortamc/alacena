/// Categorías de la despensa (agrupan la lista y el catálogo de chips).
enum PantryCategory {
  vegetables('Verduras', '🥬'),
  fruits('Frutas', '🍎'),
  proteins('Carnes y pescados', '🍗'),
  dairy('Lácteos y huevos', '🥚'),
  grains('Granos y pastas', '🍝'),
  pantry('Despensa', '🫙'),
  condiments('Condimentos', '🧂'),
  drinks('Bebidas', '🧃'),
  frozen('Congelados', '🧊'),
  other('Otros', '🛒');

  const PantryCategory(this.label, this.emoji);

  final String label;
  final String emoji;

  static PantryCategory fromName(String? name) =>
      PantryCategory.values.firstWhere(
        (c) => c.name == name,
        orElse: () => PantryCategory.other,
      );
}
