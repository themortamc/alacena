import 'dart:convert';

enum ScanMode { pantry, meal }

enum AiMode {
  auto,
  cactusLocal,
  geminiCloud,
  groqCloud,
  ollamaLocal,
}

enum PipelineStepStatus { pending, working, done, skipped }

class PipelineStep {
  const PipelineStep({
    required this.id,
    required this.title,
    required this.subtitle,
    this.status = PipelineStepStatus.pending,
  });

  final String id;
  final String title;
  final String subtitle;
  final PipelineStepStatus status;

  PipelineStep copyWith({PipelineStepStatus? status, String? subtitle}) {
    return PipelineStep(
      id: id,
      title: title,
      subtitle: subtitle ?? this.subtitle,
      status: status ?? this.status,
    );
  }
}

class UserSession {
  const UserSession({
    required this.id,
    required this.name,
    required this.email,
    this.isGuest = false,
  });

  final String id;
  final String name;
  final String email;
  final bool isGuest;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'isGuest': isGuest,
      };

  factory UserSession.fromJson(Map<String, dynamic> json) {
    return UserSession(
      id: json['id'] as String? ?? 'guest',
      name: json['name'] as String? ?? 'Invitado',
      email: json['email'] as String? ?? '',
      isGuest: json['isGuest'] as bool? ?? false,
    );
  }
}

class LocalModelInfo {
  const LocalModelInfo({
    required this.slug,
    required this.name,
    required this.sizeMb,
    required this.supportsVision,
    required this.description,
    this.isDownloaded = false,
  });

  final String slug;
  final String name;
  final int sizeMb;
  final bool supportsVision;
  final String description;
  final bool isDownloaded;

  LocalModelInfo copyWith({bool? isDownloaded}) {
    return LocalModelInfo(
      slug: slug,
      name: name,
      sizeMb: sizeMb,
      supportsVision: supportsVision,
      description: description,
      isDownloaded: isDownloaded ?? this.isDownloaded,
    );
  }
}

class DetectedIngredient {
  const DetectedIngredient({
    required this.name,
    this.quantity = '',
    this.expiresInDays,
    this.kcal,
  });

  final String name;
  final String quantity;
  final int? expiresInDays;

  /// Calorías estimadas de esta porción (solo en el análisis de platos).
  final int? kcal;

  factory DetectedIngredient.fromJson(Map<String, dynamic> json, {String defaultQuantity = '1 unidad'}) {
    return DetectedIngredient(
      name: json['name'] as String? ?? 'Ingrediente',
      quantity: json['quantity'] as String? ?? defaultQuantity,
      expiresInDays: (json['expiresInDays'] as num?)?.toInt(),
      kcal: (json['kcal'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'expiresInDays': expiresInDays,
        if (kcal != null) 'kcal': kcal,
      };
}

class NutritionSummary {
  const NutritionSummary({
    required this.kcal,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    this.utilizationScore = 90,
    this.grade = 'A',
    this.fiberGrams,
    this.sugarGrams,
    this.saturatedFatGrams,
    this.sodiumMg,
    this.cholesterolMg,
  });

  final int kcal;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final int utilizationScore;
  final String grade;

  /// Multiplica todas las cantidades (por ejemplo 2 porciones de un paquete).
  NutritionSummary scaled(double f) {
    int? k(int? v) => v == null ? null : (v * f).round();
    return NutritionSummary(
      kcal: (kcal * f).round(),
      proteinGrams: (proteinGrams * f).round(),
      carbsGrams: (carbsGrams * f).round(),
      fatGrams: (fatGrams * f).round(),
      utilizationScore: utilizationScore,
      grade: grade,
      fiberGrams: k(fiberGrams),
      sugarGrams: k(sugarGrams),
      saturatedFatGrams: k(saturatedFatGrams),
      sodiumMg: k(sodiumMg),
      cholesterolMg: k(cholesterolMg),
    );
  }

  /// Detalle extra (solo análisis de platos); null si la IA no lo estimó.
  final int? fiberGrams;
  final int? sugarGrams;
  final int? saturatedFatGrams;
  final int? sodiumMg;
  final int? cholesterolMg;

  factory NutritionSummary.fromJson(Map<String, dynamic> json) {
    return NutritionSummary(
      kcal: (json['kcal'] as num?)?.toInt() ?? 0,
      proteinGrams: (json['proteinGrams'] as num?)?.toInt() ?? 0,
      carbsGrams: (json['carbsGrams'] as num?)?.toInt() ?? 0,
      fatGrams: (json['fatGrams'] as num?)?.toInt() ?? 0,
      utilizationScore: (json['utilizationScore'] as num?)?.toInt() ?? 90,
      grade: json['grade'] as String? ?? 'A',
      fiberGrams: (json['fiberGrams'] as num?)?.toInt(),
      sugarGrams: (json['sugarGrams'] as num?)?.toInt(),
      saturatedFatGrams: (json['saturatedFatGrams'] as num?)?.toInt(),
      sodiumMg: (json['sodiumMg'] as num?)?.toInt(),
      cholesterolMg: (json['cholesterolMg'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toJson() => {
        'kcal': kcal,
        'proteinGrams': proteinGrams,
        'carbsGrams': carbsGrams,
        'fatGrams': fatGrams,
        'utilizationScore': utilizationScore,
        'grade': grade,
        if (fiberGrams != null) 'fiberGrams': fiberGrams,
        if (sugarGrams != null) 'sugarGrams': sugarGrams,
        if (saturatedFatGrams != null) 'saturatedFatGrams': saturatedFatGrams,
        if (sodiumMg != null) 'sodiumMg': sodiumMg,
        if (cholesterolMg != null) 'cholesterolMg': cholesterolMg,
      };
}

class MealSuggestion {
  const MealSuggestion({
    required this.day,
    required this.mealType,
    required this.name,
    required this.minutes,
    required this.nutrition,
    required this.ingredients,
    required this.steps,
    this.usesHomeIngredients = true,
  });

  final String day;
  final String mealType;
  final String name;
  final int minutes;
  final NutritionSummary nutrition;
  final List<String> ingredients;
  final List<String> steps;
  final bool usesHomeIngredients;

  factory MealSuggestion.fromJson(Map<String, dynamic> json) {
    return MealSuggestion(
      day: json['day'] as String? ?? 'Hoy',
      mealType: json['mealType'] as String? ?? 'Almuerzo',
      name: json['name'] as String? ?? 'Plato saludable',
      minutes: (json['minutes'] as num?)?.toInt() ?? 20,
      nutrition: NutritionSummary.fromJson(
        (json['nutrition'] as Map<String, dynamic>?) ?? const {},
      ),
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      steps: (json['steps'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      usesHomeIngredients: json['usesHomeIngredients'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'day': day,
        'mealType': mealType,
        'name': name,
        'minutes': minutes,
        'nutrition': nutrition.toJson(),
        'ingredients': ingredients,
        'steps': steps,
        'usesHomeIngredients': usesHomeIngredients,
      };
}

class ShoppingItemSuggestion {
  const ShoppingItemSuggestion({
    required this.name,
    required this.quantity,
    required this.aisle,
    required this.estimatedPrice,
  });

  final String name;
  final String quantity;
  final String aisle;
  final double estimatedPrice;

  factory ShoppingItemSuggestion.fromJson(Map<String, dynamic> json) {
    return ShoppingItemSuggestion(
      name: json['name'] as String? ?? '',
      quantity: json['quantity'] as String? ?? '1',
      aisle: json['aisle'] as String? ?? 'Almacén',
      estimatedPrice: (json['estimatedPrice'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'quantity': quantity,
        'aisle': aisle,
        'estimatedPrice': estimatedPrice,
      };
}

class AlacenaAnalysisResult {
  const AlacenaAnalysisResult({
    required this.mode,
    required this.engineUsed,
    required this.usedFallback,
    required this.summaryTitle,
    required this.ingredients,
    required this.meals,
    required this.shoppingList,
    required this.zeroWasteTips,
    required this.dailyNutrition,
    required this.wasteAvoidedKg,
    required this.currency,
    required this.estimatedShoppingCost,
    this.confidence,
    this.assumptions = const [],
    this.isPackage = false,
    this.servingSize,
    this.servingsPerPackage,
    this.warnings = const [],
  });

  final ScanMode mode;
  final String engineUsed;
  final bool usedFallback;
  final String summaryTitle;
  final List<DetectedIngredient> ingredients;
  final List<MealSuggestion> meals;
  final List<ShoppingItemSuggestion> shoppingList;
  final List<String> zeroWasteTips;
  final NutritionSummary dailyNutrition;
  final double wasteAvoidedKg;
  final String currency;
  final double estimatedShoppingCost;

  /// Qué tan segura está la IA de la estimación del plato: 'alta', 'media' o 'baja'.
  final String? confidence;

  /// Supuestos que hizo (porciones, aceite, salsas...). Se muestran al usuario.
  final List<String> assumptions;

  /// Foto de un envoltorio o paquete: los valores de [dailyNutrition] son por
  /// [servingSize] (la porción de la etiqueta), no por todo el contenido.
  final bool isPackage;
  final String? servingSize;
  final int? servingsPerPackage;

  /// Avisos de la etiqueta ("Exceso en azúcares", "Alto en sodio"...).
  final List<String> warnings;

  String toWhatsAppShoppingText() {
    if (shoppingList.isEmpty) {
      return 'Lista Alacena: ya tenés todo lo necesario en casa.';
    }
    final buffer = StringBuffer('Lista de compras Alacena:\n');
    for (final item in shoppingList) {
      buffer.writeln('- ${item.name} (${item.quantity}) [${item.aisle}]');
    }
    buffer.writeln(
      'Total estimado: ${estimatedShoppingCost.toStringAsFixed(0)} $currency',
    );
    return buffer.toString().trim();
  }

  factory AlacenaAnalysisResult.fromJson(
    Map<String, dynamic> json, {
    required ScanMode mode,
    required String engineUsed,
    bool usedFallback = false,
  }) {
    return AlacenaAnalysisResult(
      mode: mode,
      engineUsed: engineUsed,
      usedFallback: usedFallback,
      summaryTitle: json['summaryTitle'] as String? ?? 'Análisis completado',
      ingredients: (json['ingredients'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          // En un paquete la lista de ingredientes no trae cantidades.
          .map((e) => DetectedIngredient.fromJson(e, defaultQuantity: json['isPackage'] == true ? '' : '1 unidad'))
          .toList(),
      meals: (json['meals'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(MealSuggestion.fromJson)
          .toList(),
      shoppingList: (json['shoppingList'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ShoppingItemSuggestion.fromJson)
          .toList(),
      zeroWasteTips: (json['zeroWasteTips'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      dailyNutrition: NutritionSummary.fromJson(
        (json['dailyNutrition'] as Map<String, dynamic>?) ?? const {},
      ),
      wasteAvoidedKg: (json['wasteAvoidedKg'] as num?)?.toDouble() ?? 1.2,
      currency: json['currency'] as String? ?? 'MXN',
      estimatedShoppingCost:
          (json['estimatedShoppingCost'] as num?)?.toDouble() ?? 0,
      confidence: json['confidence'] as String?,
      assumptions: (json['assumptions'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isPackage: json['isPackage'] as bool? ?? false,
      servingSize: json['servingSize'] as String?,
      servingsPerPackage: (json['servingsPerPackage'] as num?)?.toInt(),
      warnings: (json['warnings'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  /// Extrae un JSON válido aunque el modelo local responda con texto o ```json.
  static Map<String, dynamic>? tryExtractJsonObject(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'```json\s*', caseSensitive: false), '')
        .replaceAll('```', '')
        .trim();
    final start = cleaned.indexOf('{');
    final end = cleaned.lastIndexOf('}');
    if (start == -1 || end <= start) return null;
    try {
      final decoded = jsonDecode(cleaned.substring(start, end + 1));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  factory AlacenaAnalysisResult.mock({
    required ScanMode mode,
    String currency = 'MXN',
    String engineUsed = 'Demo local (fallback)',
    bool packaged = false,
  }) {
    if (mode == ScanMode.meal && packaged) {
      return AlacenaAnalysisResult(
        mode: ScanMode.meal,
        engineUsed: engineUsed,
        usedFallback: true,
        summaryTitle: 'Galletitas de avena y miel',
        ingredients: const [
          DetectedIngredient(name: 'Harina de trigo'),
          DetectedIngredient(name: 'Avena'),
          DetectedIngredient(name: 'Azúcar'),
          DetectedIngredient(name: 'Aceite vegetal'),
          DetectedIngredient(name: 'Miel'),
        ],
        meals: const [],
        shoppingList: const [],
        zeroWasteTips: const [
          'Cerrá bien el paquete para que no se ablanden.',
        ],
        dailyNutrition: const NutritionSummary(
          kcal: 130,
          proteinGrams: 2,
          carbsGrams: 20,
          fatGrams: 5,
          utilizationScore: 60,
          grade: 'C',
          fiberGrams: 1,
          sugarGrams: 7,
          saturatedFatGrams: 2,
          sodiumMg: 95,
          cholesterolMg: 0,
        ),
        wasteAvoidedKg: 0,
        currency: currency,
        estimatedShoppingCost: 0,
        confidence: 'media',
        assumptions: const ['Valores de ejemplo: no se leyó ninguna etiqueta real.'],
        isPackage: true,
        servingSize: '3 galletitas (28 g)',
        servingsPerPackage: 8,
        warnings: const ['Exceso en azúcares'],
      );
    }
    if (mode == ScanMode.meal) {
      return AlacenaAnalysisResult(
        mode: ScanMode.meal,
        engineUsed: engineUsed,
        usedFallback: true,
        summaryTitle: 'Bowl de pollo con arroz y vegetales',
        ingredients: const [
          DetectedIngredient(name: 'Pechuga de pollo', quantity: '150 g', kcal: 248),
          DetectedIngredient(name: 'Arroz cocido', quantity: '1 taza (180 g)', kcal: 205),
          DetectedIngredient(name: 'Brócoli y zanahoria', quantity: '120 g', kcal: 45),
          DetectedIngredient(name: 'Aceite de oliva', quantity: '1 cdita', kcal: 42),
        ],
        meals: const [
          MealSuggestion(
            day: 'Hoy',
            mealType: 'Almuerzo',
            name: 'Bowl de pollo con arroz y vegetales',
            minutes: 15,
            nutrition: NutritionSummary(
              kcal: 540,
              proteinGrams: 42,
              carbsGrams: 58,
              fatGrams: 14,
              utilizationScore: 94,
              grade: 'A',
              fiberGrams: 6,
              sugarGrams: 5,
              saturatedFatGrams: 3,
              sodiumMg: 420,
              cholesterolMg: 110,
            ),
            ingredients: [
              '150 g pechuga de pollo',
              '1 taza de arroz',
              '120 g vegetales mixtos',
            ],
            steps: [
              'Equilibrado en proteínas y fibra.',
              'Buena porción de carbohidratos complejos para energía sostenida.',
            ],
          ),
        ],
        shoppingList: const [],
        zeroWasteTips: const [
          'Si te sobra arroz cocido, guárdalo en recipiente hermético hasta 48 h para un salteado rápido.',
          'Los tallos de brócoli se pueden picar finos y sumar a tortillas o sopas.',
        ],
        dailyNutrition: const NutritionSummary(
          kcal: 540,
          proteinGrams: 42,
          carbsGrams: 58,
          fatGrams: 14,
          utilizationScore: 94,
          grade: 'A',
          fiberGrams: 6,
          sugarGrams: 5,
          saturatedFatGrams: 3,
          sodiumMg: 420,
          cholesterolMg: 110,
        ),
        wasteAvoidedKg: 0.4,
        currency: currency,
        estimatedShoppingCost: 0,
        confidence: 'media',
        assumptions: const [
          'Porción de pollo de unos 150 g y una taza de arroz cocido.',
          'Aceite de oliva: una cucharadita.',
        ],
      );
    }

    return AlacenaAnalysisResult(
      mode: ScanMode.pantry,
      engineUsed: engineUsed,
      usedFallback: true,
      summaryTitle: 'Plan semanal con 88% de aprovechamiento',
      ingredients: const [
        DetectedIngredient(
          name: 'Espinaca fresca',
          quantity: '1 atado',
          expiresInDays: 2,
        ),
        DetectedIngredient(
          name: 'Huevos',
          quantity: '6 unidades',
          expiresInDays: 7,
        ),
        DetectedIngredient(
          name: 'Tomates',
          quantity: '4 unidades',
          expiresInDays: 3,
        ),
        DetectedIngredient(name: 'Arroz', quantity: '1 kg'),
        DetectedIngredient(name: 'Lentejas', quantity: '500 g'),
      ],
      meals: const [
        MealSuggestion(
          day: 'Día 1',
          mealType: 'Almuerzo',
          name: 'Omelette de espinaca y tomate con arroz',
          minutes: 15,
          nutrition: NutritionSummary(
            kcal: 520,
            proteinGrams: 28,
            carbsGrams: 54,
            fatGrams: 19,
            utilizationScore: 96,
            grade: 'A+',
          ),
          ingredients: ['3 huevos', '1 puñado de espinaca', '1 tomate', 'Arroz'],
          steps: [
            'Saltea la espinaca y el tomate picado por 3 minutos.',
            'Agrega los huevos batidos y cocina a fuego medio 4 minutos.',
            'Sirve acompañado de arroz blanco.',
          ],
        ),
        MealSuggestion(
          day: 'Día 2',
          mealType: 'Almuerzo',
          name: 'Guiso rápido de lentejas con tomate',
          minutes: 25,
          nutrition: NutritionSummary(
            kcal: 590,
            proteinGrams: 31,
            carbsGrams: 76,
            fatGrams: 12,
            utilizationScore: 92,
            grade: 'A',
          ),
          ingredients: ['200 g lentejas', '2 tomates', 'Cebolla', 'Zanahoria'],
          steps: [
            'Sofríe cebolla y zanahoria picadas 5 minutos.',
            'Suma tomate triturado, lentejas y agua; cocina 20 minutos.',
          ],
        ),
        MealSuggestion(
          day: 'Día 3',
          mealType: 'Cena',
          name: 'Arroz salteado con huevo y verduras',
          minutes: 15,
          nutrition: NutritionSummary(
            kcal: 480,
            proteinGrams: 22,
            carbsGrams: 62,
            fatGrams: 15,
            utilizationScore: 90,
            grade: 'A',
          ),
          ingredients: ['1 taza arroz cocido', '2 huevos', 'Espinaca restante'],
          steps: [
            'Saltea el arroz en sartén caliente con un toque de aceite.',
            'Incorpora los huevos revueltos y las hojas de espinaca al final.',
          ],
        ),
      ],
      shoppingList: [
        ShoppingItemSuggestion(
          name: 'Cebolla',
          quantity: '2 unidades',
          aisle: 'Verdulería',
          estimatedPrice: currency == 'ARS' ? 1200 : 22,
        ),
        ShoppingItemSuggestion(
          name: 'Zanahoria',
          quantity: '500 g',
          aisle: 'Verdulería',
          estimatedPrice: currency == 'ARS' ? 950 : 18,
        ),
        ShoppingItemSuggestion(
          name: 'Pechuga de pollo',
          quantity: '500 g',
          aisle: 'Carnicería',
          estimatedPrice: currency == 'ARS' ? 4500 : 75,
        ),
      ],
      zeroWasteTips: const [
        'Prioriza la espinaca y los tomates en los primeros 2 días antes de que pierdan frescura.',
        'Cocina una porción extra de arroz el Día 1 para reutilizarla en el salteado del Día 3.',
      ],
      dailyNutrition: const NutritionSummary(
        kcal: 1850,
        proteinGrams: 112,
        carbsGrams: 210,
        fatGrams: 58,
        utilizationScore: 88,
        grade: 'A',
      ),
      wasteAvoidedKg: 1.6,
      currency: currency,
      estimatedShoppingCost: currency == 'ARS' ? 6650 : 115,
    );
  }
}
