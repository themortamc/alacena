import 'dart:convert';

import 'package:http/http.dart' as http;

import 'service_models.dart';

/// Lo que se le pide a la IA para una foto de comida (plato o paquete).
///
/// La IA da gramos y valores por 100 g de cada alimento; las cuentas las hace
/// [MealEstimate.toResult], que no se equivoca sumando.
String buildMealPrompt({String notes = '', List<String> corrections = const []}) {
  final description = notes.trim().isEmpty
      ? 'El usuario no agregó descripción: estima solo con la foto y baja la confianza si hay dudas.'
      : 'Descripción del usuario (dato confiable, manda sobre lo que parece en la foto: '
          'qué es, cantidades, cocción, aceite, ingredientes ocultos): "${notes.trim()}".';
  final memory = corrections.isEmpty
      ? ''
      : '\nCorrecciones que este usuario hizo antes (aplícalas solo si es la misma comida):\n'
          '${corrections.map((c) => '- $c').join('\n')}\n';
  return '''
Eres un nutricionista experto en estimar comidas a partir de fotos. Tu objetivo es el menor error posible en calorías y macros, sin sesgo: ni de más ni de menos.
$description
$memory
Primero decide qué muestra la foto: "plato" (comida servida o suelta) o "paquete" (envoltorio, envase, lata, botella o etiqueta de un producto).

Si es un PLATO:
1) Fija la escala con algo de tamaño conocido (plato llano unos 26 cm, plato de postre 19 cm, tenedor 19 cm, mano) y calcula el volumen de cada alimento: superficie × altura. Ten en cuenta lo que queda tapado debajo de otros alimentos.
2) Pasa de volumen a gramos con la densidad de cada alimento (hojas sueltas pesan muy poco; carne, arroz cocido, puré y legumbres, alrededor de 0,8 a 1,05 g/ml).
3) Lista CADA alimento por separado, cocido y como se come, sin huesos ni cáscaras. La grasa de cocción, aderezos y salsas van como alimentos aparte, con los gramos que realmente quedan en la comida.
4) Para cada uno da sus valores por 100 g según tablas estándar (USDA) para esa misma forma de cocción. No sumes tú: la app hace las cuentas.

Si es un PAQUETE: lee la tabla nutricional tal cual y respeta la porción que indica. Un solo elemento en "items", con "grams" = gramos de una porción y sus valores por 100 g. Si la tabla no se ve, pon "labelRead": false y estima por tipo de producto. Transcribe el código de barras solo si se leen todos sus números. En "warnings" van los sellos de la etiqueta ("Exceso en azúcares", "Exceso en sodio"...).

Si un dato que no se ve cambiaría el total más de un 15 % (aceite, tipo de leche, relleno, azúcar, tamaño) y el usuario no lo aclaró, haz UNA pregunta corta con 2 a 4 respuestas posibles. Si no hace falta, "question" es null.

Responde ÚNICAMENTE con un JSON válido:
{"kind":"plato","title":"Nombre corto","confidence":"alta | media | baja","items":[{"name":"Arroz blanco cocido","grams":180,"kcal":130,"protein":2.7,"carbs":28,"fat":0.3,"fiber":0.4,"sugar":0.1,"satFat":0.1,"sodiumMg":1}],"assumptions":["Arroz: 1 taza al ras"],"question":{"text":"¿Con cuánto aceite se cocinó?","options":["Sin aceite","1 cucharada","2 cucharadas"]},"barcode":null,"brand":null,"servingSize":null,"servingsPerPackage":null,"labelRead":null,"warnings":[]}
Si en la foto no hay comida ni un producto, devuelve "items": [].
''';
}

/// Valores por 100 g de un alimento.
class Per100 {
  const Per100({required this.kcal, required this.protein, required this.carbs, required this.fat, this.fiber, this.sugar, this.satFat, this.sodiumMg});

  final double kcal, protein, carbs, fat;
  final double? fiber, sugar, satFat, sodiumMg;
}

class EstimatedItem {
  const EstimatedItem(this.name, this.grams, this.per100);

  final String name;
  final double grams;
  final Per100 per100;
}

double? _num(Object? v) => switch (v) {
      final num n when n.isFinite && n >= 0 => n.toDouble(),
      final String s => double.tryParse(s.replaceAll(',', '.')),
      _ => null,
    };

/// Respuesta de la IA para una foto de comida, antes de hacer las cuentas.
class MealEstimate {
  const MealEstimate({
    required this.isPackage,
    required this.title,
    required this.items,
    this.confidence,
    this.assumptions = const [],
    this.question,
    this.barcode,
    this.brand,
    this.servingSize,
    this.servingsPerPackage,
    this.labelRead = false,
    this.warnings = const [],
  });

  final bool isPackage;
  final String title;
  final List<EstimatedItem> items;
  final String? confidence;
  final List<String> assumptions;
  final MealQuestion? question;
  final String? barcode;
  final String? brand;
  final String? servingSize;
  final int? servingsPerPackage;
  final bool labelRead;
  final List<String> warnings;

  /// `null` si la IA no respondió con el formato pedido.
  static MealEstimate? tryParse(Map<String, dynamic> j) {
    final rawItems = j['items'];
    if (rawItems is! List) return null;
    List<String> texts(Object? v) => [for (final e in v is List ? v : const []) e.toString()];
    String? text(Object? v) => v == null || v.toString().trim().isEmpty ? null : v.toString().trim();

    final items = <EstimatedItem>[];
    for (final i in rawItems.whereType<Map<String, dynamic>>()) {
      final grams = _num(i['grams']);
      final kcal = _num(i['kcal']);
      // 900 kcal/100 g es grasa pura: más que eso es un error de la IA.
      if (grams == null || grams == 0 || kcal == null || kcal > 910) continue;
      items.add(EstimatedItem(
        text(i['name']) ?? 'Alimento',
        grams,
        Per100(
          kcal: kcal,
          protein: _num(i['protein']) ?? 0,
          carbs: _num(i['carbs']) ?? 0,
          fat: _num(i['fat']) ?? 0,
          fiber: _num(i['fiber']),
          sugar: _num(i['sugar']),
          satFat: _num(i['satFat']),
          sodiumMg: _num(i['sodiumMg']),
        ),
      ));
    }
    final q = j['question'];
    final options = q is Map ? texts(q['options']) : const <String>[];
    return MealEstimate(
      isPackage: j['kind'] == 'paquete',
      title: text(j['title']) ?? 'Comida',
      items: items,
      confidence: text(j['confidence']),
      assumptions: texts(j['assumptions']),
      question: q is Map && text(q['text']) != null && options.length > 1
          ? MealQuestion(text(q['text'])!, options.take(4).toList())
          : null,
      barcode: text(j['barcode']),
      brand: text(j['brand']),
      servingSize: text(j['servingSize']),
      servingsPerPackage: _num(j['servingsPerPackage'])?.round(),
      labelRead: j['labelRead'] == true,
      warnings: texts(j['warnings']),
    );
  }

  /// Paquete sin tabla a la vista: usa la de Open Food Facts si apareció.
  MealEstimate withProduct(FoodFactsProduct? p) {
    if (!isPackage || labelRead || items.isEmpty) return this;
    return MealEstimate(
      isPackage: true,
      title: title,
      items: p == null
          ? items
          : [EstimatedItem(items.first.name, p.servingGrams ?? items.first.grams, p.per100)],
      confidence: p == null ? 'baja' : (p.byBarcode ? 'alta' : 'media'),
      assumptions: [
        p == null
            ? 'No se ve la tabla nutricional: fotografíala para tener el valor exacto'
            : 'Tabla nutricional de Open Food Facts: ${p.name}',
        // Los supuestos de la IA eran sobre valores que ya no se usan.
        if (p == null) ...assumptions,
      ],
      question: p == null ? question : null,
      barcode: barcode,
      brand: brand,
      servingSize: p?.servingGrams == null ? servingSize : null,
      servingsPerPackage: p?.servingGrams == null ? servingsPerPackage : null,
      warnings: warnings,
    );
  }

  AlacenaAnalysisResult toResult(String engine) {
    double sum(double Function(Per100 p) f) => items.fold(0, (s, i) => s + i.grams * f(i.per100) / 100);
    int? optional(double? Function(Per100 p) f) =>
        items.every((i) => f(i.per100) == null) ? null : sum((p) => f(p) ?? 0).round();
    return AlacenaAnalysisResult(
      mode: ScanMode.meal,
      engineUsed: engine,
      usedFallback: false,
      summaryTitle: title,
      ingredients: [
        for (final i in items)
          DetectedIngredient(
            name: i.name,
            quantity: '${i.grams.round()} g',
            kcal: (i.grams * i.per100.kcal / 100).round(),
          ),
      ],
      meals: const [],
      shoppingList: const [],
      tips: const [],
      dailyNutrition: NutritionSummary(
        kcal: sum((p) => p.kcal).round(),
        proteinGrams: sum((p) => p.protein).round(),
        carbsGrams: sum((p) => p.carbs).round(),
        fatGrams: sum((p) => p.fat).round(),
        fiberGrams: optional((p) => p.fiber),
        sugarGrams: optional((p) => p.sugar),
        saturatedFatGrams: optional((p) => p.satFat),
        sodiumMg: optional((p) => p.sodiumMg),
      ),
      currency: 'ARS',
      estimatedShoppingCost: 0,
      confidence: confidence,
      assumptions: assumptions,
      question: question,
      isPackage: isPackage,
      servingSize: isPackage ? servingSize ?? '${items.first.grams.round()} g' : null,
      servingsPerPackage: servingsPerPackage,
      warnings: warnings,
    );
  }
}

/// Producto envasado encontrado en Open Food Facts.
class FoodFactsProduct {
  const FoodFactsProduct({required this.name, required this.per100, required this.byBarcode, this.servingGrams});

  final String name;
  final Per100 per100;
  final bool byBarcode;
  final double? servingGrams;
}

/// Tablas nutricionales de productos envasados (base abierta y gratuita).
class FoodFactsClient {
  FoodFactsClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;
  static const _fields = 'product_name,brands,nutriments,serving_quantity';
  static const _headers = {'User-Agent': 'Morfometro/1.0 (Android)'};

  /// Busca por código de barras y, si no está, por marca y nombre.
  /// `null` si no aparece o no hay red: la estimación sigue sin la tabla.
  Future<FoodFactsProduct?> find({String? barcode, String? brand, required String title}) async {
    final code = barcode?.replaceAll(RegExp(r'\D'), '');
    if (code != null && validBarcode(code)) {
      final p = await _get(Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {'fields': _fields}));
      final product = _parse(p?['product'], byBarcode: true);
      if (product != null) return product;
    }
    // Sin marca, el nombre solo ("galletitas de agua") trae cualquier cosa.
    if (brand == null) return null;
    final found = await _get(Uri.https('search.openfoodfacts.org', '/search', {
      'q': title.toLowerCase().contains(brand.toLowerCase()) ? title : '$brand $title',
      'page_size': '10',
      'fields': _fields,
    }));
    final hits = found?['hits'];
    for (final h in hits is List ? hits : const []) {
      final product = _parse(h, byBarcode: false);
      if (product != null && sameProduct(brand: brand, title: title, found: product.name)) return product;
    }
    return null;
  }

  Future<Map<String, dynamic>?> _get(Uri uri) async {
    try {
      final r = await _http.get(uri, headers: _headers).timeout(const Duration(seconds: 8));
      if (r.statusCode != 200) return null;
      final body = jsonDecode(utf8.decode(r.bodyBytes));
      return body is Map<String, dynamic> ? body : null;
    } catch (_) {
      return null;
    }
  }

  static FoodFactsProduct? _parse(Object? p, {required bool byBarcode}) {
    if (p is! Map || p['nutriments'] is! Map) return null;
    final n = p['nutriments'] as Map;
    double? per(String k) => _num(n['${k}_100g']);
    final kcal = per('energy-kcal'), protein = per('proteins'), carbs = per('carbohydrates'), fat = per('fat');
    if (kcal == null || kcal > 910 || protein == null || carbs == null || fat == null) return null;
    final sodium = per('sodium');
    final serving = _num(p['serving_quantity']);
    final brands = p['brands'];
    return FoodFactsProduct(
      name: [
        p['product_name'] ?? '',
        // La búsqueda devuelve ["xx:La Serenísima"]; el producto, "La Serenísima".
        (brands is List ? brands.join(' ') : '${brands ?? ''}').replaceAll('xx:', ''),
      ].join(' ').trim(),
      byBarcode: byBarcode,
      servingGrams: serving == 0 ? null : serving,
      per100: Per100(
        kcal: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fiber: per('fiber'),
        sugar: per('sugars'),
        satFat: per('saturated-fat'),
        sodiumMg: sodium == null ? null : sodium * 1000,
      ),
    );
  }

  /// Dígito verificador de EAN-8, UPC-A y EAN-13: descarta códigos mal leídos.
  static bool validBarcode(String code) {
    if (!const {8, 12, 13}.contains(code.length)) return false;
    var sum = 0;
    for (var i = 0; i < code.length - 1; i++) {
      // Desde la derecha, sin contar el verificador, los pesos son 3, 1, 3...
      sum += int.parse(code[i]) * ((code.length - 1 - i).isOdd ? 3 : 1);
    }
    return (10 - sum % 10) % 10 == int.parse(code[code.length - 1]);
  }

  /// La marca completa y casi todo el nombre tienen que coincidir: una tabla
  /// de otra variedad (light, sin azúcar) es peor que una estimación.
  static bool sameProduct({required String brand, required String title, required String found}) {
    final have = _words(found);
    final brandWords = _words(brand);
    final titleWords = _words(title).difference(brandWords);
    const variants = {'light', 'zero', 'diet', 'cero', 'descremada', 'descremado', 'integral', 'proteina', 'protein'};
    // "alfajor" y "alfajores" son la misma palabra.
    bool match(String a, String b) => (a.startsWith(b) || b.startsWith(a)) && (a.length - b.length).abs() <= 2;
    bool inFound(String w) => have.any((h) => match(h, w));
    if (brandWords.isEmpty || titleWords.isEmpty || !brandWords.every(inFound)) return false;
    if (variants.any((v) => inFound(v) != titleWords.any((t) => match(t, v)))) return false;
    return titleWords.where(inFound).length / titleWords.length >= 0.6;
  }

  static Set<String> _words(String s) {
    const from = 'áéíóúüñ', to = 'aeiouun';
    var t = s.toLowerCase();
    for (var i = 0; i < from.length; i++) {
      t = t.replaceAll(from[i], to[i]);
    }
    return t.split(RegExp(r'[^a-z0-9]+')).where((w) => w.length > 2).toSet();
  }
}
