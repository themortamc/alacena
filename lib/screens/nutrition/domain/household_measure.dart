import 'food_item.dart';

/// Una medida casera para estimar la porción sin balanza (método de la mano).
///
/// Los gramos son aproximados para un adulto; la idea es ser consistente,
/// no exacto: el progreso se ajusta mirando el peso semanal.
class HouseholdMeasure {
  const HouseholdMeasure(this.label, this.grams, this.hint);

  final String label;
  final double grams;

  /// Cómo se ve la medida (se muestra debajo de la elección).
  final String hint;
}

abstract final class HouseholdMeasures {
  static const palm = HouseholdMeasure('Palma', 100, 'Del tamaño y grosor de tu palma, sin dedos');
  static const fist = HouseholdMeasure('Puño', 150, 'Lo que ocupa tu puño cerrado (≈ 1 taza)');
  static const cupped = HouseholdMeasure('Mano ahuecada', 30, 'Lo que entra en tu mano ahuecada');
  static const thumb = HouseholdMeasure('Pulgar', 15, 'Del tamaño de tu pulgar entero');
  static const tablespoon = HouseholdMeasure('Cucharada', 15, 'Una cucharada sopera al ras');
  static const teaspoon = HouseholdMeasure('Cucharadita', 5, 'Una cucharadita de té');
  static const glass = HouseholdMeasure('Vaso', 250, 'Un vaso común lleno');

  /// Medidas que tienen sentido para [food], la más útil primero.
  static List<HouseholdMeasure> forFood(FoodItem food) {
    // Crudo o seco: el puño (pensado para cocido) daría casi el triple.
    if (measuredCooked(food)) return const [tablespoon];
    final unit = _unitFor(food.nameEs);
    final base = switch (food.category) {
      FoodCategory.poultry ||
      FoodCategory.beef ||
      FoodCategory.pork ||
      FoodCategory.lamb ||
      FoodCategory.fish =>
        const [palm, HouseholdMeasure('Media palma', 50, 'La mitad de tu palma')],
      FoodCategory.grain || FoodCategory.legume =>
        const [fist, HouseholdMeasure('Medio puño', 75, 'Medio puño cerrado (≈ ½ taza)'), tablespoon],
      FoodCategory.vegetable => const [
          HouseholdMeasure('Puño', 100, 'Verdura picada que ocupa tu puño'),
          HouseholdMeasure('Dos puños', 200, 'Un plato de ensalada o verduras'),
        ],
      FoodCategory.fruit => const [fist],
      FoodCategory.dairy => const [
          HouseholdMeasure('Taza', 240, 'Una taza de leche o yogur'),
          HouseholdMeasure('Dos pulgares', 30, 'Queso: del tamaño de dos pulgares juntos'),
          tablespoon,
        ],
      FoodCategory.nut => const [cupped, thumb],
      FoodCategory.fat => const [thumb, tablespoon, teaspoon],
      FoodCategory.drink => const [glass],
      FoodCategory.spice => const [teaspoon],
    };
    return [?unit, ...base];
  }

  /// Arroz, fideos y legumbres se miden cocidos: el puño sobre la versión
  /// cruda o seca casi triplica las calorías.
  static bool measuredCooked(FoodItem food) {
    if (food.category != FoodCategory.grain && food.category != FoodCategory.legume) return false;
    final n = food.nameEs.toLowerCase();
    return n.contains('crud') || n.contains('seco') || n.contains('seca');
  }

  static HouseholdMeasure? _unitFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('polvo') || n.contains('deshidrat') || n.contains('seco')) return null;
    if (n.startsWith('huevo entero') || n.startsWith('huevo,')) {
      return const HouseholdMeasure('Huevo', 50, 'Un huevo grande');
    }
    if (n.startsWith('clara de huevo')) return const HouseholdMeasure('Clara', 33, 'Una clara de huevo grande');
    if (n.startsWith('plátano,')) return const HouseholdMeasure('Banana', 118, 'Una banana mediana');
    if (n.startsWith('manzana')) return const HouseholdMeasure('Manzana', 180, 'Una manzana mediana');
    if (n.startsWith('naranja')) return const HouseholdMeasure('Naranja', 130, 'Una naranja mediana');
    return null;
  }
}

/// "1", "½", "1½", "2"... para cantidades de medio en medio.
String formatHalves(double count) {
  final whole = count.floor();
  final half = (count - whole) >= 0.5;
  if (whole == 0) return half ? '½' : '0';
  return half ? '$whole½' : '$whole';
}
