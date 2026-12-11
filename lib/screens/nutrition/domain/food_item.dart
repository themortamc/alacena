/// Modelo de un alimento individual con sus valores por 100 g.
///
/// Los datos vienen de USDA FoodData Central (SR Legacy 2018-04) y se cargan
/// desde `data/food_database.dart`. Un valor `null` significa que USDA no
/// reporta ese nutriente para el alimento: no se inventa ni se asume cero.
library;

/// Categorías que el módulo muestra al usuario.
enum FoodCategory {
  vegetable('Verdura', '🥦'),
  fruit('Fruta', '🍎'),
  poultry('Aves', '🍗'),
  beef('Res', '🥩'),
  pork('Cerdo', '🥓'),
  lamb('Cordero y caza', '🍖'),
  fish('Pescado y mariscos', '🐟'),
  legume('Legumbres', '🫘'),
  grain('Cereales', '🌾'),
  dairy('Lácteos y huevo', '🥛'),
  nut('Frutos secos', '🥜'),
  fat('Grasas y aceites', '🫒'),
  drink('Bebidas', '🥤'),
  spice('Especias', '🌿');

  const FoodCategory(this.label, this.emoji);

  final String label;
  final String emoji;

  static FoodCategory fromKey(String key) {
    for (final category in values) {
      if (category.name == key) return category;
    }
    return FoodCategory.vegetable;
  }
}

/// Un nutriente listado en la ficha del alimento.
class Micronutrient {
  const Micronutrient({
    required this.label,
    required this.unit,
    required this.amount,
    required this.reference,
    this.isLimit = false,
  });

  final String label;
  final String unit;
  final double amount;

  /// Referencia diaria para adulto (o límite máximo, si [isLimit]).
  final double reference;
  final bool isLimit;

  /// Porcentaje de la referencia diaria, sin tope (puede pasar de 100).
  double get dailyPercent => reference <= 0 ? 0 : amount / reference * 100;

  String get amountLabel => '${formatNutrientAmount(amount)} $unit';
}

/// Formatea una cantidad sin decimales innecesarios.
String formatNutrientAmount(double value) {
  if (value >= 100) return value.round().toString();
  if (value >= 10) return value.toStringAsFixed(1).replaceAll('.0', '');
  if (value >= 1) return value.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  if (value >= 0.01) return value.toStringAsFixed(3).replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
  return value.toStringAsExponential(1);
}

/// Alimento individual. Todos los valores son por 100 g de producto.
class FoodItem {
  const FoodItem({
    required this.fdcId,
    required this.category,
    required this.nameEs,
    required this.nameEn,
    required this.kcal,
    required this.protein,
    required this.fat,
    required this.carbs,
    this.fiber,
    this.sugar,
    this.sodium,
    this.calcium,
    this.iron,
    this.magnesium,
    this.phosphorus,
    this.potassium,
    this.zinc,
    this.copper,
    this.manganese,
    this.selenium,
    this.vitaminA,
    this.vitaminC,
    this.thiamin,
    this.riboflavin,
    this.niacin,
    this.vitaminB6,
    this.folate,
    this.vitaminB12,
    this.choline,
    this.vitaminD,
    this.vitaminE,
    this.vitaminK,
    this.omega3,
    this.transFat,
  });

  final int fdcId;
  final FoodCategory category;
  final String nameEs;
  final String nameEn;

  // Macronutrientes (g / 100 g).
  final double kcal;
  final double protein;
  final double fat;
  final double carbs;
  final double? fiber;
  final double? sugar;

  // Minerales (mg / 100 g salvo selenio, en µg).
  final double? sodium;
  final double? calcium;
  final double? iron;
  final double? magnesium;
  final double? phosphorus;
  final double? potassium;
  final double? zinc;
  final double? copper;
  final double? manganese;
  final double? selenium;

  // Vitaminas (mg / 100 g salvo A, folato, B12, D y K, en µg).
  final double? vitaminA;
  final double? vitaminC;
  final double? thiamin;
  final double? riboflavin;
  final double? niacin;
  final double? vitaminB6;
  final double? folate;
  final double? vitaminB12;
  final double? choline;
  final double? vitaminD;
  final double? vitaminE;
  final double? vitaminK;

  /// Suma de EPA + DHA + DPA + ALA (g / 100 g).
  final double? omega3;
  final double? transFat;

  bool get isDrink => category == FoodCategory.drink;
  bool get isSpice => category == FoodCategory.spice;

  /// Nutrientes disponibles para la tabla de micronutrientes.
  List<Micronutrient> get micronutrients {
    final list = <Micronutrient>[
      if (sodium != null)
        Micronutrient(label: 'Sodio', unit: 'mg', amount: sodium!, reference: 2000, isLimit: true),
      if (calcium != null) Micronutrient(label: 'Calcio', unit: 'mg', amount: calcium!, reference: 800),
      if (iron != null) Micronutrient(label: 'Hierro', unit: 'mg', amount: iron!, reference: 14),
      if (magnesium != null) Micronutrient(label: 'Magnesio', unit: 'mg', amount: magnesium!, reference: 375),
      if (phosphorus != null) Micronutrient(label: 'Fósforo', unit: 'mg', amount: phosphorus!, reference: 700),
      if (potassium != null) Micronutrient(label: 'Potasio', unit: 'mg', amount: potassium!, reference: 2000),
      if (zinc != null) Micronutrient(label: 'Zinc', unit: 'mg', amount: zinc!, reference: 10),
      if (copper != null) Micronutrient(label: 'Cobre', unit: 'mg', amount: copper!, reference: 0.9),
      if (manganese != null) Micronutrient(label: 'Manganeso', unit: 'mg', amount: manganese!, reference: 2.3),
      if (selenium != null) Micronutrient(label: 'Selenio', unit: 'µg', amount: selenium!, reference: 55),
      if (vitaminA != null) Micronutrient(label: 'Vitamina A', unit: 'µg', amount: vitaminA!, reference: 800),
      if (vitaminC != null) Micronutrient(label: 'Vitamina C', unit: 'mg', amount: vitaminC!, reference: 80),
      if (thiamin != null) Micronutrient(label: 'Tiamina (B1)', unit: 'mg', amount: thiamin!, reference: 1.1),
      if (riboflavin != null) Micronutrient(label: 'Riboflavina (B2)', unit: 'mg', amount: riboflavin!, reference: 1.3),
      if (niacin != null) Micronutrient(label: 'Niacina (B3)', unit: 'mg', amount: niacin!, reference: 16),
      if (vitaminB6 != null) Micronutrient(label: 'Vitamina B6', unit: 'mg', amount: vitaminB6!, reference: 1.4),
      if (folate != null) Micronutrient(label: 'Folato (B9)', unit: 'µg', amount: folate!, reference: 200),
      if (vitaminB12 != null) Micronutrient(label: 'Vitamina B12', unit: 'µg', amount: vitaminB12!, reference: 2.4),
      if (choline != null) Micronutrient(label: 'Colina', unit: 'mg', amount: choline!, reference: 425),
      if (vitaminD != null) Micronutrient(label: 'Vitamina D', unit: 'µg', amount: vitaminD!, reference: 5),
      if (vitaminE != null) Micronutrient(label: 'Vitamina E', unit: 'mg', amount: vitaminE!, reference: 12),
      if (vitaminK != null) Micronutrient(label: 'Vitamina K', unit: 'µg', amount: vitaminK!, reference: 75),
      if (omega3 != null) Micronutrient(label: 'Omega-3', unit: 'g', amount: omega3!, reference: 1.6),
    ];
    return list;
  }

  /// Cantidad de un nutriente concreto por 100 g, si existe.
  double? nutrientByKey(String key) {
    return switch (key) {
      'protein' => protein,
      'fat' => fat,
      'carbs' => carbs,
      'fiber' => fiber,
      'sugar' => sugar,
      'sodium' => sodium,
      'calcium' => calcium,
      'iron' => iron,
      'magnesium' => magnesium,
      'phosphorus' => phosphorus,
      'potassium' => potassium,
      'zinc' => zinc,
      'copper' => copper,
      'manganese' => manganese,
      'selenium' => selenium,
      'vitaminA' => vitaminA,
      'vitaminC' => vitaminC,
      'thiamin' => thiamin,
      'riboflavin' => riboflavin,
      'niacin' => niacin,
      'vitaminB6' => vitaminB6,
      'folate' => folate,
      'vitaminB12' => vitaminB12,
      'choline' => choline,
      'vitaminD' => vitaminD,
      'vitaminE' => vitaminE,
      'vitaminK' => vitaminK,
      'omega3' => omega3,
      _ => null,
    };
  }
}
