import 'dart:math' as math;

import '../data/food_repository.dart';
import 'food_item.dart';

/// Busca la ficha USDA más probable para un nombre de despensa
/// ("Pechuga de pollo", "Palta", "Atún en lata").
class FoodMatcher {
  FoodMatcher._();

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
}
