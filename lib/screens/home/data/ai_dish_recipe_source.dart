import 'dart:async';

import '../../../models/models.dart';
import '../../../services/services.dart';
import 'dish_recipe_source.dart';

/// Busca los ingredientes de un plato con la IA configurada por el usuario
/// (Gemini / Groq / Ollama, vía `CloudAiClient` de lib/services) y, si no hay
/// IA disponible o falla, usa el catálogo local.
class AiDishRecipeSource implements DishRecipeSource {
  AiDishRecipeSource({
    required this.config,
    CloudAiClient? client,
    this._fallback = const LocalDishCatalog(),
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? CloudAiClient();

  final AiConfigService config;
  final CloudAiClient _client;
  final DishRecipeSource _fallback;
  final Duration timeout;

  /// Platos ya resueltos por la IA (no se vuelve a consultar en la sesión).
  final Map<String, Dish> _cache = {};

  @override
  List<Dish> get catalog => _fallback.catalog;

  @override
  Future<DishLookup> find(String query) async {
    final key = IngredientName.normalize(query);
    final cached = _cache[key];
    if (cached != null) return DishFound(cached);

    final dish = await _askAi(query);
    if (dish != null) {
      _cache[key] = dish;
      return DishFound(dish);
    }
    return _fallback.find(query);
  }

  Future<Dish?> _askAi(String query) async {
    final prompt = DishPrompt.build(query);
    try {
      final raw = await _call(prompt)?.timeout(timeout);
      if (raw == null) return null;
      return DishPrompt.parse(raw);
    } catch (_) {
      return null; // sin internet, key inválida, JSON roto → catálogo
    }
  }

  Future<String>? _call(String prompt) {
    final gemini = config.geminiApiKey.trim();
    final groq = config.groqApiKey.trim();
    final ollama = config.ollamaBaseUrl.trim();
    switch (config.mode) {
      case AiMode.geminiCloud when gemini.isNotEmpty:
        return _client.analyzeWithGemini(apiKey: gemini, prompt: prompt);
      case AiMode.groqCloud when groq.isNotEmpty:
        return _client.analyzeWithGroq(apiKey: groq, prompt: prompt);
      case AiMode.ollamaLocal when ollama.isNotEmpty:
        return _client.analyzeWithOllama(
          baseUrl: ollama,
          model: config.ollamaModel,
          prompt: prompt,
        );
      case AiMode.auto:
        if (gemini.isNotEmpty) {
          return _client.analyzeWithGemini(apiKey: gemini, prompt: prompt);
        }
        if (groq.isNotEmpty) {
          return _client.analyzeWithGroq(apiKey: groq, prompt: prompt);
        }
        return null;
      default:
        return null;
    }
  }
}

/// Prompt y parser para "ingredientes de un plato".
///
/// TODO(ProPlayer on Bush): mover el texto del prompt a `lib/prompts/` cuando
/// definas las reglas de producto; el parser puede quedarse aquí.
abstract final class DishPrompt {
  static String build(String dishName) => '''
Eres un asistente de cocina peruana y latinoamericana.
El usuario quiere preparar: "$dishName".
Devuelve SOLO un objeto JSON (sin texto adicional) con este formato:
{
  "found": true,
  "name": "nombre correcto del plato en español",
  "emoji": "un emoji",
  "servings": 4,
  "minutes": 30,
  "nutritionPerServing": {"kcal": 500, "protein": 20, "carbs": 60, "fat": 15},
  "ingredients": [
    {"name": "Tomate", "quantity": 2, "unit": "u", "optional": false}
  ]
}
Reglas:
- "unit" debe ser una de: "u", "g", "kg", "ml", "l", "paq".
- Usa nombres de ingredientes simples y genéricos, en singular (ej. "Cebolla", "Pollo", "Arroz").
- Marca "optional": true solo para guarniciones o adornos.
- Incluye sal y aceite solo si son imprescindibles.
- Si "$dishName" no es un plato o receta reconocible, responde {"found": false}.
''';

  static Dish? parse(String raw) {
    final json = AlacenaAnalysisResult.tryExtractJsonObject(raw);
    if (json == null || json['found'] == false) return null;
    final name = (json['name'] as String?)?.trim();
    final list = json['ingredients'] as List<dynamic>?;
    if (name == null || name.isEmpty || list == null || list.isEmpty) return null;

    final requirements = <DishRequirement>[];
    for (final e in list.whereType<Map<String, dynamic>>()) {
      final n = (e['name'] as String?)?.trim();
      final q = (e['quantity'] as num?)?.toDouble();
      if (n == null || n.isEmpty || q == null || q <= 0) continue;
      requirements.add(DishRequirement(
        name: IngredientName.display(n),
        quantity: q,
        unit: _unit(e['unit'] as String?),
        optional: e['optional'] == true,
      ));
    }
    if (requirements.isEmpty) return null;

    final n = json['nutritionPerServing'] as Map<String, dynamic>? ?? const {};
    int i(String k) => (n[k] as num?)?.round() ?? 0;
    return Dish(
      name: IngredientName.display(name),
      emoji: (json['emoji'] as String?)?.trim().isNotEmpty == true ? json['emoji'] as String : '🍽️',
      servings: ((json['servings'] as num?)?.toInt() ?? 2).clamp(1, 12),
      minutes: ((json['minutes'] as num?)?.toInt() ?? 30).clamp(1, 600),
      nutritionPerServing: Macros(kcal: i('kcal'), protein: i('protein'), carbs: i('carbs'), fat: i('fat')),
      requirements: requirements,
    );
  }

  static MeasureUnit _unit(String? raw) => switch (raw?.trim().toLowerCase()) {
        'g' => MeasureUnit.gram,
        'kg' => MeasureUnit.kilogram,
        'ml' => MeasureUnit.milliliter,
        'l' => MeasureUnit.liter,
        'paq' => MeasureUnit.pack,
        _ => MeasureUnit.parse(raw ?? '') ?? MeasureUnit.unit,
      };
}
