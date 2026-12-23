import 'dart:math' as math;

import '../../../models/models.dart';
import '../data/food_repository.dart';
import '../utils/nutrition_format.dart';
import 'benefit_engine.dart';
import 'calorie_calculator.dart';
import 'food_item.dart';
import 'nutrition_target.dart';
import 'personalization_engine.dart';

/// Nivel de recomendación de un alimento de la despensa.
enum CoachTier {
  recommended,
  lessRecommended,
  filtered,
  expired,
  noData,
}

/// Un alimento de la despensa ya cruzado con la base USDA y el perfil.
class PantryFoodInsight {
  const PantryFoodInsight({
    required this.item,
    required this.food,
    required this.tier,
    required this.score,
    required this.reasons,
    required this.portionLabel,
    required this.servingGrams,
    required this.servingMacros,
    required this.benefits,
    required this.daysToExpire,
    this.filterReason,
  });

  final PantryItem item;
  final FoodItem? food;
  final CoachTier tier;
  final double score;
  final List<String> reasons;

  /// Porción sugerida (o límite, si es "menos recomendado").
  final String portionLabel;
  final double servingGrams;
  final Macros servingMacros;
  final FoodBenefitReport? benefits;
  final int? daysToExpire;

  /// Motivo por el que se filtró (dieta, alergia o vencido).
  final String? filterReason;

  String get displayName => item.displayName;
  bool get hasFood => food != null;
  bool get isExpiring => daysToExpire != null && daysToExpire! >= 0 && daysToExpire! <= 3;

  String get per100Label {
    final f = food;
    if (f == null) return 'Sin ficha nutricional';
    return '${f.kcal.round()} kcal · P ${f.protein.round()} · '
        'C ${f.carbs.round()} · G ${f.fat.round()} / 100 g';
  }

  String get servingLabel {
    final m = servingMacros;
    return '${m.kcal} kcal · P ${m.protein} · C ${m.carbs} · G ${m.fat}';
  }
}

/// Una idea de plato construida solo con lo que hay en la despensa.
class MealIdea {
  const MealIdea({
    required this.name,
    required this.why,
    required this.ingredients,
    required this.approxMacros,
    required this.minutes,
    required this.emoji,
  });

  final String name;
  final String why;
  final List<String> ingredients;
  final Macros approxMacros;
  final int minutes;
  final String emoji;
}

/// Resultado completo del recomendador.
class PantryCoachResult {
  const PantryCoachResult({
    required this.recommended,
    required this.lessRecommended,
    required this.filtered,
    required this.expired,
    required this.noData,
    required this.mealIdeas,
    required this.wasteTips,
    required this.personalization,
    required this.target,
    required this.expiringNames,
    required this.matchedCount,
  });

  final List<PantryFoodInsight> recommended;
  final List<PantryFoodInsight> lessRecommended;
  final List<PantryFoodInsight> filtered;
  final List<PantryFoodInsight> expired;
  final List<PantryFoodInsight> noData;
  final List<MealIdea> mealIdeas;
  final List<String> wasteTips;
  final PersonalizationAnalysis personalization;
  final NutritionTarget target;
  final List<String> expiringNames;
  final int matchedCount;

  bool get hasAnyFood => matchedCount > 0;
  bool get isEmpty => matchedCount == 0 && noData.isEmpty;
}

/// Cruza la despensa con la base de 2.916 alimentos y con las metas del
/// usuario. Es lógica pura: no llama a la IA y se puede probar sin red.
///
/// La IA se usa después para enriquecer el texto y las ideas de platos; estos
/// filtros numéricos son los que garantizan que nunca se recomiende algo que
/// no entra en la dieta, que el usuario evita o que está vencido.
class PantryCoachEngine {
  PantryCoachEngine({
    FoodRepository? repository,
    BenefitEngine? benefitEngine,
  })  : _repository = repository ?? FoodRepository.instance,
        _benefits = benefitEngine ?? const BenefitEngine();

  final FoodRepository _repository;
  final BenefitEngine _benefits;

  static const _references = <String, double>{
    'protein': 50,
    'fiber': 25,
    'vitaminC': 80,
    'vitaminA': 800,
    'calcium': 800,
    'iron': 14,
    'vitaminB12': 2.4,
    'folate': 200,
    'magnesium': 375,
    'potassium': 2000,
    'omega3': 1.6,
    'zinc': 10,
    'selenium': 55,
    'vitaminE': 12,
    'vitaminK': 75,
    'choline': 425,
    'vitaminD': 5,
  };

  static const _labels = <String, String>{
    'protein': 'Proteína',
    'fiber': 'Fibra',
    'vitaminC': 'Vitamina C',
    'vitaminA': 'Vitamina A',
    'calcium': 'Calcio',
    'iron': 'Hierro',
    'vitaminB12': 'Vitamina B12',
    'folate': 'Folato',
    'magnesium': 'Magnesio',
    'potassium': 'Potasio',
    'omega3': 'Omega-3',
    'zinc': 'Zinc',
    'selenium': 'Selenio',
    'vitaminE': 'Vitamina E',
    'vitaminK': 'Vitamina K',
    'choline': 'Colina',
    'vitaminD': 'Vitamina D',
  };

  static const _units = <String, String>{
    'protein': 'g',
    'fiber': 'g',
    'vitaminC': 'mg',
    'vitaminA': 'µg',
    'calcium': 'mg',
    'iron': 'mg',
    'vitaminB12': 'µg',
    'folate': 'µg',
    'magnesium': 'mg',
    'potassium': 'mg',
    'omega3': 'g',
    'zinc': 'mg',
    'selenium': 'µg',
    'vitaminE': 'mg',
    'vitaminK': 'µg',
    'choline': 'mg',
    'vitaminD': 'µg',
  };

  PantryCoachResult analyze({
    required List<PantryItem> items,
    required ProfileSettings profile,
    required NutritionTarget target,
    required String personalizationNotes,
    required DateTime today,
  }) {
    final personalization = PersonalizationEngine.analyze(personalizationNotes);
    final recommended = <PantryFoodInsight>[];
    final lessRecommended = <PantryFoodInsight>[];
    final filtered = <PantryFoodInsight>[];
    final expired = <PantryFoodInsight>[];
    final noData = <PantryFoodInsight>[];
    final expiringNames = <String>[];
    final matchCache = <String, FoodItem?>{};
    var matched = 0;

    for (final item in items) {
      final days = item.daysToExpire(today);
      if (item.isExpired(today)) {
        expired.add(PantryFoodInsight(
          item: item,
          food: null,
          tier: CoachTier.expired,
          score: 0,
          reasons: const ['Vencido: no lo uses.'],
          portionLabel: item.quantityLabel,
          servingGrams: 0,
          servingMacros: Macros.zero,
          benefits: null,
          daysToExpire: days,
          filterReason: 'Vencido',
        ));
        continue;
      }

      final normalizedName = normalizeFoodText(item.name);
      final food = matchCache.putIfAbsent(
        normalizedName,
        () => matchFood(item.name, _repository),
      );
      final exclusion = _filterReason(item, food, profile);
      if (exclusion != null) {
        filtered.add(PantryFoodInsight(
          item: item,
          food: food,
          tier: CoachTier.filtered,
          score: 0,
          reasons: [exclusion],
          portionLabel: item.quantityLabel,
          servingGrams: 0,
          servingMacros: Macros.zero,
          benefits: food == null ? null : _benefits.analyze(food),
          daysToExpire: days,
          filterReason: exclusion,
        ));
        continue;
      }

      if (food == null) {
        noData.add(PantryFoodInsight(
          item: item,
          food: null,
          tier: CoachTier.noData,
          score: 0,
          reasons: const [
            'No está en la base USDA de alimentos individuales; no inventamos '
                'sus macros.',
          ],
          portionLabel: item.quantityLabel,
          servingGrams: 0,
          servingMacros: Macros.zero,
          benefits: null,
          daysToExpire: days,
        ));
        continue;
      }

      matched++;
      if (days != null && days <= profile.expiryWarningDays) {
        expiringNames.add(item.displayName);
      }

      final portion = _portionFor(food, item);
      final macros = _macrosFor(food, portion.grams);
      final score = _score(
        food: food,
        macros: macros,
        target: target,
        personalization: personalization,
        daysToExpire: days,
        profile: profile,
      );
      final tier = score >= 45 ? CoachTier.recommended : CoachTier.lessRecommended;
      final reasons = _reasonsFor(
        food: food,
        macros: macros,
        servingGrams: portion.grams,
        tier: tier,
        target: target,
        personalization: personalization,
        daysToExpire: days,
      );

      final insight = PantryFoodInsight(
        item: item,
        food: food,
        tier: tier,
        score: score,
        reasons: reasons,
        portionLabel: tier == CoachTier.recommended
            ? 'Porción sugerida: ${_portionText(portion, item)}'
            : 'Máximo sugerido: ${_portionText(portion, item)}',
        servingGrams: portion.grams,
        servingMacros: macros,
        benefits: _benefits.analyze(food),
        daysToExpire: days,
      );
      (tier == CoachTier.recommended ? recommended : lessRecommended).add(insight);
    }

    recommended.sort(_byScoreThenExpiry);
    lessRecommended.sort(_byScoreThenExpiry);
    filtered.sort((a, b) => a.displayName.compareTo(b.displayName));
    expired.sort((a, b) => a.displayName.compareTo(b.displayName));
    noData.sort((a, b) => a.displayName.compareTo(b.displayName));
    expiringNames.sort();

    final valid = [...recommended, ...lessRecommended];
    return PantryCoachResult(
      recommended: recommended.take(8).toList(),
      lessRecommended: lessRecommended.take(5).toList(),
      filtered: filtered,
      expired: expired,
      noData: noData,
      mealIdeas: _mealIdeas(valid, target),
      wasteTips: _wasteTips(valid, profile, expiringNames),
      personalization: personalization,
      target: target,
      expiringNames: expiringNames,
      matchedCount: matched,
    );
  }

  // ---------------------------------------------------------------------------
  // Búsqueda del alimento individual
  // ---------------------------------------------------------------------------

  /// Encuentra la ficha USDA más probable para un nombre de despensa.
  ///
  /// Tolera nombres como "Pechuga de pollo", "Atún en lata" o "Palta", y
  /// descarta los alimentos procesados que no están en la base.
  static FoodItem? matchFood(String rawName, FoodRepository repository) {
    final clean = normalizeFoodText(rawName);
    if (clean.isEmpty) return null;

    final terms = <String>{clean};
    terms.addAll(_alternatives(clean));
    final withoutDescriptors = _stripDescriptors(clean);
    if (withoutDescriptors.isNotEmpty) {
      terms.add(withoutDescriptors);
      terms.addAll(_alternatives(withoutDescriptors));
    }

    FoodItem? best;
    var bestScore = 0.0;
    for (final term in terms) {
      final found = repository.search(term, limit: 12);
      for (final food in found) {
        // Se puntúa contra el término (incluye sinónimos) y contra el nombre
        // original: así "palta" encuentra "Aguacate" y "pechuga de pollo"
        // prefiere la ficha base sobre una preparación.
        final score = math.max(
          _nameScore(clean, food.nameEs),
          _nameScore(term, food.nameEs),
        );
        if (score > bestScore) {
          best = food;
          bestScore = score;
        }
      }
      if (bestScore >= 95) break;
    }
    return bestScore >= 40 ? best : null;
  }

  static double _nameScore(String query, String candidateRaw) {
    final candidate = normalizeFoodText(candidateRaw);
    if (candidate == query) return 100;
    final qTokens = _tokens(query);
    final cTokens = _tokens(candidate);
    if (qTokens.isEmpty || cTokens.isEmpty) return 0;

    var score = 0.0;
    if (candidate.startsWith(query)) score += 75;
    if (candidate.contains(query)) score += 55;

    final shared = qTokens.intersection(cTokens).length;
    if (shared > 0) {
      score += 20 + shared / qTokens.length * 25;
    }
    if (qTokens.every(cTokens.contains)) score += 15;

    // Preferir el alimento base sobre preparaciones largas.
    score -= candidate.split(' ').length * 0.8;
    if (candidate.contains('cocido') || candidate.contains('cocida')) score -= 4;
    if (candidate.contains('crudo') || candidate.contains('cruda')) score += 2;
    return score;
  }

  static Set<String> _tokens(String value) => value
      .split(' ')
      .where((t) => t.length > 2 && !_stopWords.contains(t))
      .toSet();

  static const _stopWords = {'con', 'sin', 'del', 'las', 'los', 'para', 'por'};

  static Set<String> _alternatives(String normalized) {
    const map = <String, List<String>>{
      'palta': ['aguacate'],
      'aguacate': ['palta'],
      'choclo': ['maiz'],
      'maiz': ['choclo'],
      'frutilla': ['fresa'],
      'fresa': ['frutilla'],
      'durazno': ['melocoton'],
      'melocoton': ['durazno'],
      'poroto': ['frijol'],
      'frejol': ['frijol'],
      'frijol': ['poroto'],
      'arveja': ['guisante'],
      'guisante': ['arveja'],
      'vainita': ['judia verde'],
      'aji': ['chile'],
      'chile': ['aji'],
      'calabaza': ['zapallo'],
      'zapallo': ['calabaza'],
      'papa': ['patata'],
      'patata': ['papa'],
      'batata': ['camote'],
      'camote': ['batata'],
      'mani': ['cacahuate'],
      'cacahuate': ['mani'],
      'carne molida': ['carne picada'],
      'carne picada': ['carne molida'],
      'pechuga de pollo': ['pollo'],
      'jugo': ['zumo'],
    };
    final result = <String>{};
    for (final entry in map.entries) {
      if (normalized.contains(entry.key)) result.addAll(entry.value);
    }
    return result;
  }

  static String _stripDescriptors(String value) {
    const descriptors = [
      'fresco',
      'fresca',
      'frescos',
      'frescas',
      'crudo',
      'cruda',
      'crudos',
      'crudas',
      'cocido',
      'cocida',
      'cocidos',
      'cocidas',
      'congelado',
      'congelada',
      'congelados',
      'congeladas',
      'en lata',
      'envasado',
      'envasada',
      'entero',
      'entera',
      'natural',
      'frito',
      'frita',
      'asado',
      'asada',
      'a la plancha',
      'picado',
      'picada',
      'molido',
      'molida',
      'sin piel',
      'con piel',
      'sin sal',
      'light',
    ];
    var result = value;
    for (final d in descriptors) {
      result = result.replaceAll(RegExp('\\b${RegExp.escape(d)}\\b'), ' ');
    }
    return result.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  // ---------------------------------------------------------------------------
  // Filtros de perfil
  // ---------------------------------------------------------------------------

  static String? _filterReason(
    PantryItem item,
    FoodItem? food,
    ProfileSettings profile,
  ) {
    for (final excluded in profile.excludedIngredients) {
      final itemMatch = IngredientName.sameIngredient(item.name, excluded);
      final foodMatch = food != null &&
          (IngredientName.sameIngredient(food.nameEs, excluded) ||
              _mentionsIngredient(food.nameEs, excluded));
      if (itemMatch || foodMatch) return 'Evitas este ingrediente';
    }

    if (food == null) return null;
    final diet = profile.diet;
    if (diet == DietType.omnivore) return null;

    final name = normalizeFoodText(food.nameEs);
    final isEgg = name.contains('huevo');
    final isFish = food.category == FoodCategory.fish;
    final isMeat = food.category == FoodCategory.poultry ||
        food.category == FoodCategory.beef ||
        food.category == FoodCategory.pork ||
        food.category == FoodCategory.lamb;

    switch (diet) {
      case DietType.omnivore:
        return null;
      case DietType.vegetarian:
        if (isMeat || isFish) return 'No entra en tu dieta vegetariana';
        return null;
      case DietType.vegan:
        if (isMeat || isFish) return 'No entra en tu dieta vegana';
        if (food.category == FoodCategory.dairy) {
          return 'No entra en tu dieta vegana';
        }
        return null;
      case DietType.pescatarian:
        if (isMeat) return 'No entra en tu dieta pescetariana';
        return null;
      case DietType.carnivore:
        if (food.category == FoodCategory.vegetable ||
            food.category == FoodCategory.fruit ||
            food.category == FoodCategory.grain ||
            food.category == FoodCategory.legume ||
            food.category == FoodCategory.nut ||
            food.category == FoodCategory.spice ||
            food.category == FoodCategory.drink) {
          return 'No entra en tu dieta carnívora';
        }
        if (food.category == FoodCategory.fat && !name.contains('mantequilla')) {
          return 'No entra en tu dieta carnívora';
        }
        return null;
      case DietType.keto:
        if (food.category == FoodCategory.grain ||
            food.category == FoodCategory.legume) {
          return 'No compatible con keto';
        }
        if (food.category == FoodCategory.fruit && food.carbs > 10) {
          return 'Fruta con demasiados carbohidratos para keto';
        }
        if (food.category == FoodCategory.vegetable && food.carbs > 15) {
          return 'Verdura con demasiados carbohidratos para keto';
        }
        if (food.category == FoodCategory.dairy && (food.sugar ?? 0) > 5) {
          return 'Lácteo con azúcar para keto';
        }
        return null;
      case DietType.paleo:
        if (food.category == FoodCategory.grain ||
            food.category == FoodCategory.legume) {
          return 'No entra en tu dieta paleo';
        }
        if (food.category == FoodCategory.dairy && !isEgg) {
          return 'No entra en tu dieta paleo';
        }
        if (name.contains('azucar')) return 'No entra en tu dieta paleo';
        return null;
      case DietType.glutenFree:
        if (food.category == FoodCategory.grain && !_isGlutenFreeGrain(name)) {
          return 'Puede contener gluten';
        }
        return null;
    }
  }

  /// true si [foodName] contiene [ingredient] como palabra completa (o al
  /// inicio de una variante, como "tomate" en "tomate cherry"), sin confundir
  /// "sal" con "salmón".
  static bool _mentionsIngredient(String foodName, String ingredient) {
    final food = normalizeFoodText(foodName);
    final target = normalizeFoodText(ingredient);
    if (target.isEmpty) return false;
    if (food == target || food.startsWith('$target ')) return true;
    if (food.endsWith(' $target') || food.contains(' $target ')) return true;
    return _tokens(food).contains(target);
  }

  static bool _isGlutenFreeGrain(String name) {
    const safe = [
      'arroz',
      'maiz',
      'quinoa',
      'polenta',
      'amaranto',
      'trigo sarraceno',
      'alforfon',
      'mijo',
    ];
    return safe.any(name.contains);
  }

  // ---------------------------------------------------------------------------
  // Porciones y macros
  // ---------------------------------------------------------------------------

  ({double grams, double units}) _portionFor(FoodItem food, PantryItem item) {
    final base = _baseServingGrams(food);
    final available = _availableGrams(item, food);
    // Nunca se sugiere más de lo que hay; con cantidades muy chicas (sal,
    // especias) se muestra la porción real en lugar de un mínimo artificial.
    final grams =
        available > 0 ? math.min(base, available).toDouble() : base;
    final unitGrams = _gramsPerUnit(food);
    return (grams: grams, units: grams / unitGrams);
  }

  static double _baseServingGrams(FoodItem food) {
    final name = normalizeFoodText(food.nameEs);
    if (name.contains('aceite') || name.contains('manteca')) return 10;
    if (name.contains('mantequilla')) return 10;
    if (name.contains('azucar')) return 5;
    if (name.contains('sal')) return 1;
    if (name.contains('leche')) return 250;
    if (name.contains('yogur')) return 200;
    if (name.contains('queso')) return 30;
    return switch (food.category) {
      FoodCategory.spice => 2,
      FoodCategory.fat => 10,
      FoodCategory.nut => 30,
      FoodCategory.drink => 250,
      FoodCategory.grain => 60,
      FoodCategory.legume => 70,
      FoodCategory.vegetable => 100,
      FoodCategory.fruit => 130,
      FoodCategory.poultry ||
      FoodCategory.beef ||
      FoodCategory.pork ||
      FoodCategory.lamb ||
      FoodCategory.fish =>
        120,
      FoodCategory.dairy => 150,
    };
  }

  static double _gramsPerUnit(FoodItem food) {
    final name = normalizeFoodText(food.nameEs);
    const units = <String, double>{
      'huevo': 50,
      'platano': 118,
      'banana': 118,
      'manzana': 182,
      'naranja': 131,
      'mandarina': 88,
      'limon': 60,
      'tomate': 123,
      'papa': 150,
      'patata': 150,
      'batata': 130,
      'camote': 130,
      'cebolla': 110,
      'ajo': 3,
      'zanahoria': 60,
      'palta': 150,
      'aguacate': 150,
      'pimiento': 120,
      'choclo': 90,
      'maiz': 90,
      'pepino': 200,
      'calabacin': 200,
      'berenjena': 250,
      'durazno': 150,
      'pera': 178,
      'kiwi': 75,
      'fresa': 12,
      'pan': 30,
    };
    for (final entry in units.entries) {
      if (name.contains(entry.key)) return entry.value;
    }
    return switch (food.category) {
      FoodCategory.fruit => 130,
      FoodCategory.vegetable => 100,
      FoodCategory.dairy => 60,
      _ => 100,
    };
  }

  static double _availableGrams(PantryItem item, FoodItem food) {
    final quantity = item.quantity;
    if (quantity <= 0) return 0;
    return switch (item.unit.family) {
      'mass' => item.unit.convert(quantity, MeasureUnit.gram),
      'volume' => item.unit.convert(quantity, MeasureUnit.milliliter),
      'count' => quantity * _gramsPerUnit(food),
      _ => quantity * 100,
    };
  }

  static Macros _macrosFor(FoodItem food, double grams) {
    final factor = grams / 100;
    return Macros(
      kcal: (food.kcal * factor).round(),
      protein: (food.protein * factor).round(),
      carbs: (food.carbs * factor).round(),
      fat: (food.fat * factor).round(),
    );
  }

  static String _portionText(({double grams, double units}) portion, PantryItem item) {
    if (item.unit == MeasureUnit.unit && portion.units >= 0.8) {
      final units = portion.units.round();
      final label = units == 1 ? '1 unidad' : '$units unidades';
      return '$label (~${portion.grams.round()} g)';
    }
    if (item.unit == MeasureUnit.milliliter || item.unit == MeasureUnit.liter) {
      return '${portion.grams.round()} ml';
    }
    if (portion.grams < 10) {
      return '${formatGrams(portion.grams)} g';
    }
    return '${portion.grams.round()} g';
  }

  // ---------------------------------------------------------------------------
  // Puntaje y explicaciones
  // ---------------------------------------------------------------------------

  double _score({
    required FoodItem food,
    required Macros macros,
    required NutritionTarget target,
    required PersonalizationAnalysis personalization,
    required int? daysToExpire,
    required ProfileSettings profile,
  }) {
    final goal = target.goal;
    final kcalTarget = math.max(target.kcal, 1);
    final fatTarget = math.max(target.fat, 1);
    var score = 12.0;

    final proteinDensity = food.protein / math.max(food.kcal, 1) * 100;
    score += (proteinDensity / 10).clamp(0.0, 1.0) * 25;
    final fiberDensity = (food.fiber ?? 0) / math.max(food.kcal, 1) * 100;
    score += (fiberDensity / 3).clamp(0.0, 1.0) * 12;
    score += math.min(_microCount(food), 6) * 3;

    final kcalShare = macros.kcal / kcalTarget;
    switch (goal) {
      case FitnessGoal.lose:
        score += kcalShare <= 0.15 ? 15 : (kcalShare <= 0.25 ? 5 : -10);
        break;
      case FitnessGoal.gain:
        score += kcalShare >= 0.12 ? 8 : 2;
        if (food.kcal >= 300) score += 5;
        break;
      case FitnessGoal.maintain:
      case null:
        score += kcalShare >= 0.08 && kcalShare <= 0.25 ? 10 : 4;
        break;
    }

    final fatShare = macros.fat / fatTarget;
    if (goal == FitnessGoal.gain) {
      score -= math.max(0, fatShare - 0.5) * 20;
    } else {
      score -= math.max(0, fatShare - 0.35) * 40;
    }
    if ((food.sugar ?? 0) >= 15) score -= 8;
    if ((food.sodium ?? 0) >= 600) score -= 6;
    if ((food.transFat ?? 0) >= 0.1) score -= 10;
    if (food.kcal >= 500 && goal == FitnessGoal.lose) score -= 10;

    score += switch (food.category) {
      FoodCategory.vegetable => (goal == FitnessGoal.lose ? 4 : 2),
      FoodCategory.fruit => 2,
      FoodCategory.legume => 4,
      FoodCategory.fish => 4,
      FoodCategory.poultry ||
      FoodCategory.beef ||
      FoodCategory.pork ||
      FoodCategory.lamb =>
        3,
      FoodCategory.dairy => (goal == FitnessGoal.gain ? 3 : -1),
      FoodCategory.grain => (goal == FitnessGoal.gain ? 5 : 0),
      FoodCategory.nut => (goal == FitnessGoal.gain ? 5 : -3),
      FoodCategory.fat => (goal == FitnessGoal.gain ? 3 : -6),
      FoodCategory.spice || FoodCategory.drink => 0,
    };

    for (final key in personalization.nutrientKeys.take(5)) {
      final value = food.nutrientByKey(key);
      final ref = _references[key];
      if (value == null || value <= 0 || ref == null) continue;
      final pct = value / ref * 100;
      if (pct >= 30) {
        score += 8;
      } else if (pct >= 15) {
        score += 5;
      } else if (pct >= 10) {
        score += 2;
      }
    }

    if (daysToExpire != null) {
      if (daysToExpire <= 1) {
        score += 12;
      } else if (daysToExpire <= 3) {
        score += 8;
      } else if (daysToExpire <= profile.expiryWarningDays) {
        score += 4;
      }
    }

    // El puntaje se muestra solo de forma indirecta; se acota para que no
    // parezca una medición médica.
    return score.clamp(0.0, 100.0);
  }

  static int _microCount(FoodItem food) {
    var count = 0;
    for (final entry in _references.entries) {
      final value = food.nutrientByKey(entry.key);
      if (value == null || value <= 0) continue;
      if (value / entry.value * 100 >= 15) count++;
    }
    return count;
  }

  List<String> _reasonsFor({
    required FoodItem food,
    required Macros macros,
    required double servingGrams,
    required CoachTier tier,
    required NutritionTarget target,
    required PersonalizationAnalysis personalization,
    required int? daysToExpire,
  }) {
    final positives = <String>[];

    if (daysToExpire != null && daysToExpire <= 3) {
      positives.add(daysToExpire <= 0
          ? 'Vence hoy: úsalo primero.'
          : 'Úsalo primero: vence en $daysToExpire ${daysToExpire == 1 ? 'día' : 'días'}.');
    }

    if (macros.protein >= 8) {
      final pct = target.protein <= 0 ? 0 : (macros.protein / target.protein * 100).round();
      positives.add('Proteína: ${macros.protein} g por porción ($pct % de tu meta).');
    }

    final fiberGrams = _nutrientInServing(food, 'fiber', servingGrams);
    if (fiberGrams >= 3) {
      positives.add('Fibra: ${formatGrams(fiberGrams)} g por porción, útil para la saciedad.');
    }

    final focusReason = _focusReason(food, personalization);
    if (focusReason != null) positives.add(focusReason);

    final kcalShare = target.kcal <= 0 ? 0.0 : macros.kcal / target.kcal;
    final fatShare = target.fat <= 0 ? 0.0 : macros.fat / target.fat;

    if (positives.isEmpty) {
      positives.add(kcalShare <= 0.20
          ? 'Ligero: ${macros.kcal} kcal por porción '
              '(${(kcalShare * 100).round()} % de tu meta).'
          : 'Aporta ${macros.kcal} kcal y nutrientes útiles para tu plan.');
    }

    final reasons = <String>[...positives];

    if (tier == CoachTier.lessRecommended) {
      if (kcalShare > 0.25 || food.kcal >= 500) {
        reasons.add('Densidad calórica alta: ${macros.kcal} kcal por porción '
            '(${(kcalShare * 100).round()} % de tu meta).');
      }
      if (fatShare > 0.30) {
        reasons.add('Grasa: ${macros.fat} g por porción '
            '(${(fatShare * 100).round()} % de tu meta). Mide la cantidad.');
      }
      if ((food.sugar ?? 0) >= 15) {
        reasons.add('Azúcar alta: ${formatGrams(food.sugar!)} g por 100 g.');
      }
      if ((food.sodium ?? 0) >= 600) {
        reasons.add('Sodio alto: ${formatNutrientAmount(food.sodium!)} mg por 100 g.');
      }
      if (reasons.length == 1) {
        reasons.add('También es útil, pero conviene combinarlo con proteína y '
            'verduras para equilibrar el plato.');
      }
    }

    return reasons.take(4).toList();
  }

  static double _nutrientInServing(
    FoodItem food,
    String key,
    double servingGrams,
  ) {
    final value = food.nutrientByKey(key);
    if (value == null || value <= 0) return 0;
    return value * servingGrams / 100;
  }

  String? _focusReason(
    FoodItem food,
    PersonalizationAnalysis personalization,
  ) {
    if (!personalization.hasFocus) return null;
    for (final focus in personalization.focuses) {
      for (final key in focus.nutrients) {
        final value = food.nutrientByKey(key);
        final ref = _references[key];
        if (value == null || value <= 0 || ref == null) continue;
        final pct = value / ref * 100;
        if (pct < 15) continue;
        final amount = formatNutrientAmount(value);
        final unit = _units[key] ?? '';
        return '${_labels[key] ?? key}: $amount $unit por 100 g '
            '(${pct.round()} % VD) para ${focus.label.toLowerCase()}.';
      }
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Ideas de platos
  // ---------------------------------------------------------------------------

  List<MealIdea> _mealIdeas(
    List<PantryFoodInsight> valid,
    NutritionTarget target,
  ) {
    final foods = valid.where((i) => i.food != null).toList()
      ..sort((a, b) {
        final ea = a.daysToExpire ?? 999;
        final eb = b.daysToExpire ?? 999;
        final byExpiry = ea.compareTo(eb);
        if (byExpiry != 0) return byExpiry;
        return b.score.compareTo(a.score);
      });
    if (foods.isEmpty) return const [];

    final proteins = foods.where((i) => _isProtein(i.food!)).toList();
    final vegetables = foods.where((i) => i.food!.category == FoodCategory.vegetable).toList();
    final carbs = foods.where((i) => _isCarb(i.food!)).toList();
    final fats = foods.where((i) => i.food!.category == FoodCategory.fat || i.food!.category == FoodCategory.nut).toList();
    final fruits = foods.where((i) => i.food!.category == FoodCategory.fruit).toList();
    final dairy = foods.where((i) => i.food!.category == FoodCategory.dairy).toList();

    final ideas = <MealIdea>[];
    final usedNames = <String>{};

    void addIdea({
      required String name,
      required String why,
      required List<PantryFoodInsight> parts,
      required String emoji,
      int minutes = 20,
    }) {
      if (parts.isEmpty || !usedNames.add(name)) return;
      final total = parts.fold<Macros>(Macros.zero, (sum, p) => sum + p.servingMacros);
      var macros = total;
      if (target.kcal > 0 && total.kcal > target.kcal * 0.40) {
        final factor = target.kcal * 0.33 / total.kcal;
        macros = Macros(
          kcal: (total.kcal * factor).round(),
          protein: (total.protein * factor).round(),
          carbs: (total.carbs * factor).round(),
          fat: (total.fat * factor).round(),
        );
      }
      ideas.add(MealIdea(
        name: name,
        why: why,
        ingredients: [for (final p in parts) p.displayName],
        approxMacros: macros,
        minutes: minutes,
        emoji: emoji,
      ));
    }

    if (proteins.isNotEmpty && vegetables.isNotEmpty) {
      final protein = proteins.first;
      final veg = vegetables.first;
      final carb = carbs.isNotEmpty ? carbs.first : null;
      final fat = fats.isNotEmpty ? fats.first : null;
      final isEgg = normalizeFoodText(protein.food!.nameEs).contains('huevo');
      final isLegume = protein.food!.category == FoodCategory.legume;
      final name = isEgg
          ? 'Omelette de ${veg.displayName.toLowerCase()}'
          : isLegume
              ? 'Guiso de ${protein.displayName.toLowerCase()} con ${veg.displayName.toLowerCase()}'
              : 'Salteado de ${protein.displayName.toLowerCase()} con ${veg.displayName.toLowerCase()}';
      final parts = [
        protein,
        veg,
        ?carb,
        if (fat != null && fat.servingGrams <= 15) fat,
      ];
      addIdea(
        name: carb != null ? '$name y ${carb.displayName.toLowerCase()}' : name,
        why: 'Usa primero lo que está por vencer. Combina proteína, fibra y '
            'energía en un solo plato.',
        parts: parts,
        emoji: isEgg ? '🍳' : isLegume ? '🍲' : '🍽️',
        minutes: isLegume ? 30 : 20,
      );
    }

    if (proteins.isNotEmpty && vegetables.isEmpty && carbs.isNotEmpty) {
      final protein = proteins.first;
      final carb = carbs.first;
      addIdea(
        name: '${protein.displayName} con ${carb.displayName.toLowerCase()}',
        why: 'Una base simple de proteína y energía; agrega una verdura si tienes.',
        parts: [protein, carb],
        emoji: '🍛',
      );
    }

    if (fruits.isNotEmpty && (dairy.isNotEmpty || fats.isNotEmpty)) {
      final fruit = fruits.first;
      final extra = dairy.isNotEmpty ? dairy.first : fats.first;
      addIdea(
        name: 'Bowl de ${fruit.displayName.toLowerCase()} con ${extra.displayName.toLowerCase()}',
        why: 'Aprovecha la fruta madura y suma proteína o grasa buena.',
        parts: [fruit, extra],
        emoji: '🥣',
        minutes: 5,
      );
    }

    if (vegetables.isNotEmpty && ideas.length < 3) {
      final veg = vegetables.first;
      final second = vegetables.length > 1 ? vegetables[1] : null;
      addIdea(
        name: second == null
            ? 'Salteado de ${veg.displayName.toLowerCase()}'
            : 'Salteado de ${veg.displayName.toLowerCase()} y ${second.displayName.toLowerCase()}',
        why: 'Ideal para gastar verduras que están cerca de vencer.',
        parts: [veg, ?second],
        emoji: '🥬',
        minutes: 12,
      );
    }

    if (ideas.isEmpty) {
      final top = foods.first;
      addIdea(
        name: 'Aprovecha ${top.displayName.toLowerCase()}',
        why: 'Es lo que tienes más a mano; úsalo antes de que pierda frescura.',
        parts: [top],
        emoji: '♻️',
        minutes: 10,
      );
    }

    return ideas.take(3).toList();
  }

  static bool _isProtein(FoodItem food) =>
      food.category == FoodCategory.poultry ||
      food.category == FoodCategory.beef ||
      food.category == FoodCategory.pork ||
      food.category == FoodCategory.lamb ||
      food.category == FoodCategory.fish ||
      food.category == FoodCategory.legume ||
      (food.category == FoodCategory.dairy &&
          normalizeFoodText(food.nameEs).contains('huevo'));

  static bool _isCarb(FoodItem food) {
    if (food.category == FoodCategory.grain) return true;
    final name = normalizeFoodText(food.nameEs);
    return food.category == FoodCategory.vegetable &&
        (name.contains('papa') ||
            name.contains('patata') ||
            name.contains('batata') ||
            name.contains('camote') ||
            name.contains('choclo') ||
            name.contains('maiz') ||
            name.contains('yuca') ||
            name.contains('mandioca'));
  }

  // ---------------------------------------------------------------------------
  // Cero desperdicio
  // ---------------------------------------------------------------------------

  List<String> _wasteTips(
    List<PantryFoodInsight> valid,
    ProfileSettings profile,
    List<String> expiringNames,
  ) {
    final tips = <String>[];
    final expiring = valid
        .where((i) => i.daysToExpire != null && i.daysToExpire! <= profile.expiryWarningDays)
        .toList()
      ..sort((a, b) => (a.daysToExpire ?? 999).compareTo(b.daysToExpire ?? 999));

    for (final item in expiring.take(3)) {
      final days = item.daysToExpire!;
      final when = days <= 0 ? 'hoy' : days == 1 ? 'mañana' : 'en $days días';
      tips.add('Usa ${item.displayName} $when: ${_storageTip(item.food)}');
    }

    if (tips.isEmpty) {
      tips.add('No hay alimentos por vencer. Congela porciones y etiqueta la '
          'fecha para no perder comida.');
      tips.add('Planifica primero lo que ya tienes y compra después; así '
          'evitas duplicar insumos.');
    } else {
      tips.add('Si te sobra, congela en porciones individuales y anota la fecha.');
    }

    if (expiringNames.length > 1) {
      tips.add('Empieza por ${expiringNames.take(2).join(' y ')}; son los que '
          'tienen menos tiempo.');
    }
    return tips.take(4).toList();
  }

  static String _storageTip(FoodItem? food) {
    if (food == null) return 'revísalo antes de consumir.';
    final name = normalizeFoodText(food.nameEs);
    if (food.category == FoodCategory.vegetable || food.category == FoodCategory.fruit) {
      return 'lava, corta y guarda en un recipiente hermético, o cocínalo y congela.';
    }
    if (food.category == FoodCategory.poultry ||
        food.category == FoodCategory.beef ||
        food.category == FoodCategory.pork ||
        food.category == FoodCategory.lamb ||
        food.category == FoodCategory.fish) {
      return 'cocínalo hoy o congélalo por porciones; no lo dejes a temperatura ambiente.';
    }
    if (food.category == FoodCategory.dairy) {
      return 'mantenlo bien frío y revisa la fecha antes de consumirlo.';
    }
    if (name.contains('pan')) return 'tóstalo o congélalo en rebanadas.';
    if (food.category == FoodCategory.grain || food.category == FoodCategory.legume) {
      return 'guárdalo en un frasco hermético y úsalo en la próxima comida.';
    }
    return 'úsalo en la próxima comida y guárdalo en un lugar fresco.';
  }

  static int _byScoreThenExpiry(PantryFoodInsight a, PantryFoodInsight b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final ea = a.daysToExpire ?? 999;
    final eb = b.daysToExpire ?? 999;
    return ea.compareTo(eb);
  }
}
