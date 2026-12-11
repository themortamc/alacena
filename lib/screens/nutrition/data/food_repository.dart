import '../data/food_database.dart';
import '../domain/food_item.dart';

/// Repositorio local de alimentos individuales (USDA SR Legacy).
///
/// El archivo generado pesa ~640 KB; el parseo es perezoso: ocurre la primera
/// vez que se busca o se consulta un alimento y queda en memoria.
class FoodRepository {
  FoodRepository._();

  static final FoodRepository instance = FoodRepository._();

  List<FoodItem>? _items;
  Map<int, FoodItem>? _byId;

  bool get isLoaded => _items != null;

  int get count => all.length;

  List<FoodItem> get all => _items ??= _parseDatabase();

  List<FoodItem> _parseDatabase() {
    final items = <FoodItem>[];
    for (final line in foodDatabaseRaw.split('\n')) {
      if (line.trim().isEmpty) continue;
      final food = _parseLine(line);
      if (food != null) items.add(food);
    }
    return items;
  }

  FoodItem? _parseLine(String line) {
    final fields = line.split('|');
    if (fields.length < 34) return null;

    final id = int.tryParse(fields[0]);
    if (id == null) return null;
    final nameEs = fields[2].trim();
    if (nameEs.isEmpty) return null;

    double? number(int index) {
      final raw = fields[index].trim();
      if (raw.isEmpty) return null;
      return double.tryParse(raw);
    }

    final kcal = number(4);
    final protein = number(5);
    final fat = number(6);
    final carbs = number(7);
    if (kcal == null || protein == null || fat == null || carbs == null) {
      return null;
    }

    return FoodItem(
      fdcId: id,
      category: FoodCategory.fromKey(fields[1]),
      nameEs: nameEs,
      nameEn: fields[3].trim(),
      kcal: kcal,
      protein: protein,
      fat: fat,
      carbs: carbs,
      fiber: number(8),
      sugar: number(9),
      sodium: number(10),
      calcium: number(11),
      iron: number(12),
      magnesium: number(13),
      phosphorus: number(14),
      potassium: number(15),
      zinc: number(16),
      copper: number(17),
      manganese: number(18),
      selenium: number(19),
      vitaminA: number(20),
      vitaminC: number(21),
      thiamin: number(22),
      riboflavin: number(23),
      niacin: number(24),
      vitaminB6: number(25),
      folate: number(26),
      vitaminB12: number(27),
      choline: number(28),
      vitaminD: number(29),
      vitaminE: number(30),
      vitaminK: number(31),
      omega3: number(32),
      transFat: number(33),
    );
  }

  FoodItem? byId(int fdcId) {
    _byId ??= {for (final food in all) food.fdcId: food};
    return _byId![fdcId];
  }

  /// Busca por nombre en español o inglés. Acepta varias palabras y no
  /// distingue acentos ni mayúsculas.
  List<FoodItem> search(String query, {int limit = 60}) {
    final normalized = normalizeFoodText(query);
    if (normalized.isEmpty) return const [];

    final tokens = normalized.split(' ').where((t) => t.isNotEmpty).toList();
    final matches = <({FoodItem food, int score})>[];

    for (final food in all) {
      final es = normalizeFoodText(food.nameEs);
      final en = normalizeFoodText(food.nameEn);
      final haystack = '$es $en';

      var matchesAll = true;
      for (final token in tokens) {
        if (!haystack.contains(token)) {
          matchesAll = false;
          break;
        }
      }
      if (!matchesAll) continue;

      var score = 0;
      if (es == normalized) {
        score += 100;
      } else if (es.startsWith(normalized)) {
        score += 70;
      } else if (es.split(' ').any((word) => word.startsWith(normalized))) {
        score += 50;
      } else if (es.contains(normalized)) {
        score += 35;
      }
      if (en == normalized) {
        score += 60;
      } else if (en.startsWith(normalized)) {
        score += 30;
      } else if (en.contains(normalized)) {
        score += 15;
      }
      score -= food.nameEs.length ~/ 6;
      matches.add((food: food, score: score));
    }

    matches.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.food.nameEs.compareTo(b.food.nameEs);
    });

    return [for (final match in matches.take(limit)) match.food];
  }

  /// Alimentos sugeridos para la portada: uno por término, sin repetir.
  List<FoodItem> featured({List<String> terms = const ['pollo', 'huevo', 'avena', 'salmón', 'lentejas', 'espinaca', 'aguacate', 'arroz integral']}) {
    final result = <FoodItem>[];
    final seen = <int>{};
    for (final term in terms) {
      final found = search(term, limit: 1);
      if (found.isEmpty) continue;
      final food = found.first;
      if (seen.add(food.fdcId)) result.add(food);
    }
    return result;
  }
}

/// Normaliza texto para búsquedas: minúsculas, sin acentos y con espacios
/// simples. También se usa en las pruebas.
String normalizeFoodText(String value) {
  const accents = {
    'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a', 'ã': 'a',
    'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
    'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
    'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o', 'õ': 'o',
    'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
    'ñ': 'n', 'ç': 'c',
  };
  final buffer = StringBuffer();
  for (final rune in value.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    buffer.write(accents[char] ?? char);
  }
  return buffer
      .toString()
      .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}
