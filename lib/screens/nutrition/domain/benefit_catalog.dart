import '../data/food_repository.dart';
import 'food_item.dart';

/// Un beneficio concreto que el usuario puede elegir ("Corazón", "Tiroides"…).
///
/// No es contenido inventado: cada beneficio agrupa nutrientes que la base
/// USDA sí reporta y que tienen una función reconocida. El catálogo solo sirve
/// para ordenar y explicar; los valores siempre salen de `FoodItem`.
class BenefitFocus {
  const BenefitFocus({
    required this.id,
    required this.title,
    required this.emoji,
    required this.summary,
    required this.nutrients,
  });

  final String id;
  final String title;
  final String emoji;
  final String summary;

  /// Claves que entiende `FoodItem.nutrientByKey`.
  final List<String> nutrients;
}

/// Un nutriente que destaca dentro de un alimento para un beneficio.
class BenefitHighlight {
  const BenefitHighlight({
    required this.key,
    required this.label,
    required this.unit,
    required this.amount,
    required this.percent,
  });

  final String key;
  final String label;
  final String unit;
  final double amount;
  final double percent;

  String get amountLabel =>
      '${formatNutrientAmount(amount)} $unit · ${percent.round()} %';
}

/// Alimento rankeado para un beneficio.
class BenefitFoodMatch {
  const BenefitFoodMatch({
    required this.food,
    required this.score,
    required this.highlights,
  });

  final FoodItem food;
  final double score;
  final List<BenefitHighlight> highlights;
}

/// Referencias diarias usadas para ordenar (adulto sano, UE/USDA aproximadas).
class NutrientReference {
  const NutrientReference(this.key, this.label, this.unit, this.reference);

  final String key;
  final String label;
  final String unit;
  final double reference;
}

abstract final class BenefitCatalog {
  static const references = <String, NutrientReference>{
    'protein': NutrientReference('protein', 'Proteína', 'g', 50),
    'fiber': NutrientReference('fiber', 'Fibra', 'g', 25),
    'carbs': NutrientReference('carbs', 'Carbohidratos', 'g', 275),
    'fat': NutrientReference('fat', 'Grasa', 'g', 70),
    'vitaminC': NutrientReference('vitaminC', 'Vitamina C', 'mg', 80),
    'vitaminA': NutrientReference('vitaminA', 'Vitamina A', 'µg', 800),
    'calcium': NutrientReference('calcium', 'Calcio', 'mg', 800),
    'iron': NutrientReference('iron', 'Hierro', 'mg', 14),
    'vitaminB12': NutrientReference('vitaminB12', 'Vitamina B12', 'µg', 2.4),
    'folate': NutrientReference('folate', 'Folato', 'µg', 200),
    'magnesium': NutrientReference('magnesium', 'Magnesio', 'mg', 375),
    'potassium': NutrientReference('potassium', 'Potasio', 'mg', 2000),
    'omega3': NutrientReference('omega3', 'Omega-3', 'g', 1.6),
    'zinc': NutrientReference('zinc', 'Zinc', 'mg', 10),
    'selenium': NutrientReference('selenium', 'Selenio', 'µg', 55),
    'vitaminE': NutrientReference('vitaminE', 'Vitamina E', 'mg', 12),
    'vitaminK': NutrientReference('vitaminK', 'Vitamina K', 'µg', 75),
    'choline': NutrientReference('choline', 'Colina', 'mg', 425),
    'vitaminD': NutrientReference('vitaminD', 'Vitamina D', 'µg', 5),
  };

  /// Beneficios seleccionables. Todos tienen respaldo en nutrientes reales.
  static const all = <BenefitFocus>[
    BenefitFocus(
      id: 'heart',
      title: 'Corazón',
      emoji: '❤️',
      summary: 'Omega-3, potasio, magnesio y fibra para cuidar el corazón.',
      nutrients: ['omega3', 'potassium', 'magnesium', 'fiber'],
    ),
    BenefitFocus(
      id: 'thyroid',
      title: 'Tiroides',
      emoji: '🦋',
      summary: 'Selenio y zinc participan en el funcionamiento normal de la '
          'tiroides.',
      nutrients: ['selenium', 'zinc'],
    ),
    BenefitFocus(
      id: 'antioxidants',
      title: 'Antioxidantes',
      emoji: '🫧',
      summary: 'Vitaminas C y E, selenio y zinc protegen las células del '
          'daño oxidativo.',
      nutrients: ['vitaminC', 'vitaminE', 'selenium', 'zinc'],
    ),
    BenefitFocus(
      id: 'blood',
      title: 'Sangre',
      emoji: '🩸',
      summary: 'Hierro, folato, B12 y vitamina C para la formación normal de '
          'glóbulos rojos.',
      nutrients: ['iron', 'folate', 'vitaminB12', 'vitaminC'],
    ),
    BenefitFocus(
      id: 'bones',
      title: 'Huesos',
      emoji: '🦴',
      summary: 'Calcio, vitaminas D y K, y magnesio para huesos fuertes.',
      nutrients: ['calcium', 'vitaminD', 'vitaminK', 'magnesium'],
    ),
    BenefitFocus(
      id: 'immunity',
      title: 'Defensas',
      emoji: '🛡️',
      summary: 'Vitamina C, zinc, selenio y vitaminas A/D para el sistema '
          'inmune.',
      nutrients: ['vitaminC', 'zinc', 'selenium', 'vitaminA', 'vitaminD'],
    ),
    BenefitFocus(
      id: 'muscle',
      title: 'Músculo',
      emoji: '💪',
      summary: 'Proteína, potasio y magnesio para mantener y reparar el '
          'músculo.',
      nutrients: ['protein', 'potassium', 'magnesium'],
    ),
    BenefitFocus(
      id: 'digestion',
      title: 'Digestión',
      emoji: '🌱',
      summary: 'Fibra, potasio y magnesio para acompañar el tránsito '
          'intestinal.',
      nutrients: ['fiber', 'potassium', 'magnesium'],
    ),
    BenefitFocus(
      id: 'skin',
      title: 'Piel y cabello',
      emoji: '✨',
      summary: 'Vitaminas A/C/E, zinc, omega-3 y proteína para la piel y el '
          'cabello.',
      nutrients: [
        'vitaminA',
        'vitaminC',
        'vitaminE',
        'zinc',
        'omega3',
        'protein',
      ],
    ),
    BenefitFocus(
      id: 'energy',
      title: 'Energía',
      emoji: '⚡',
      summary: 'Carbohidratos, hierro, B12 y magnesio para energía y '
          'rendimiento diario.',
      nutrients: ['carbs', 'iron', 'vitaminB12', 'magnesium'],
    ),
    BenefitFocus(
      id: 'vision',
      title: 'Visión',
      emoji: '👁️',
      summary: 'Vitamina A, vitamina E y zinc para la visión normal.',
      nutrients: ['vitaminA', 'vitaminE', 'zinc'],
    ),
    BenefitFocus(
      id: 'nerves',
      title: 'Nervios y memoria',
      emoji: '🧠',
      summary: 'B12, magnesio, colina y folato para el sistema nervioso.',
      nutrients: ['vitaminB12', 'magnesium', 'choline', 'folate'],
    ),
  ];

  static BenefitFocus? byId(String id) {
    for (final focus in all) {
      if (focus.id == id) return focus;
    }
    return null;
  }

  /// Ordena los alimentos de la base para un beneficio. Se descartan las
  /// especias (se consumen en gramos). El puntaje suma el porcentaje de
  /// referencia diaria de cada nutriente del beneficio.
  static List<BenefitFoodMatch> foodsFor(
    BenefitFocus focus, {
    required FoodRepository repository,
    int limit = 24,
  }) {
    final matches = <BenefitFoodMatch>[];
    for (final food in repository.all) {
      if (food.isSpice) continue;

      final highlights = <BenefitHighlight>[];
      var score = 0.0;
      for (final key in focus.nutrients) {
        final ref = references[key];
        if (ref == null) continue;
        final amount = food.nutrientByKey(key);
        if (amount == null || amount <= 0) continue;
        final percent = amount / ref.reference * 100;
        score += percent.clamp(0, 200);
        if (percent >= 5) {
          highlights.add(BenefitHighlight(
            key: key,
            label: ref.label,
            unit: ref.unit,
            amount: amount,
            percent: percent,
          ));
        }
      }

      if (score < 10) continue;
      highlights.sort((a, b) => b.percent.compareTo(a.percent));
      matches.add(BenefitFoodMatch(
        food: food,
        score: score,
        highlights: highlights.take(3).toList(),
      ));
    }

    matches.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.food.nameEs.compareTo(b.food.nameEs);
    });
    return matches.take(limit).toList();
  }
}
