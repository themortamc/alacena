import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_config_service.dart';
import 'cloud_ai_client.dart';
import 'local_ai/local_ai_client.dart';
import 'service_models.dart';

/// Orquestador principal de IA (Local Cactus + Gemini/Groq/Ollama + Fallback).
class AiOrchestratorService extends ChangeNotifier {
  AiOrchestratorService({
    required this.config,
    LocalAiClient? localAi,
    CloudAiClient? cloudAi,
  })  : _localAi = localAi ?? createLocalAiClient(),
        _cloudAi = cloudAi ?? CloudAiClient();

  static const _lastResultKey = 'alacena_last_result_v1';

  final AiConfigService config;
  final LocalAiClient _localAi;
  final CloudAiClient _cloudAi;

  bool _isProcessing = false;
  double? _localDownloadProgress;
  String? _localDownloadStatus;
  String? _lastError;
  AlacenaAnalysisResult? _lastResult;
  List<PipelineStep> _steps = const [];

  bool get isProcessing => _isProcessing;
  bool get isLocalAiSupported => _localAi.isSupported;
  bool get isLocalModelLoaded => _localAi.isModelLoaded;
  String? get loadedLocalModel => _localAi.loadedModelSlug;
  double? get localDownloadProgress => _localDownloadProgress;
  String? get localDownloadStatus => _localDownloadStatus;
  String? get lastError => _lastError;
  AlacenaAnalysisResult? get lastResult => _lastResult;
  List<PipelineStep> get steps => _steps;

  Future<void> restoreLastResult() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastResultKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final modeName = decoded['mode'] as String? ?? 'pantry';
      final mode = modeName == 'meal' ? ScanMode.meal : ScanMode.pantry;
      _lastResult = AlacenaAnalysisResult.fromJson(
        decoded,
        mode: mode,
        engineUsed: decoded['engineUsed'] as String? ?? 'Guardado',
        usedFallback: decoded['usedFallback'] as bool? ?? false,
      );
      notifyListeners();
    } catch (_) {
      // Ignora resultados corruptos de versiones previas.
    }
  }

  Future<List<LocalModelInfo>> listLocalModels() => _localAi.listAvailableModels();

  Future<void> prepareLocalModel(String modelSlug) async {
    _localDownloadStatus = 'Descargando $modelSlug...';
    _localDownloadProgress = 0;
    notifyListeners();
    try {
      await _localAi.downloadAndInit(
        modelSlug: modelSlug,
        onProgress: (progress, status, isError) {
          _localDownloadProgress = progress;
          _localDownloadStatus = status;
          if (isError) _lastError = status;
          notifyListeners();
        },
      );
      await config.update(cactusModelSlug: modelSlug);
      _localDownloadStatus = 'Modelo $modelSlug listo offline';
      _localDownloadProgress = 1.0;
    } finally {
      notifyListeners();
    }
  }

  Future<AlacenaAnalysisResult> analyzePantry({
    Uint8List? imageBytes,
    String notes = '',
    int people = 2,
    double weeklyBudget = 500,
    String currency = 'MXN',
    String goal = 'Comer sano',
    List<String> restrictions = const [],
  }) {
    final prompt = _buildPantryPrompt(
      notes: notes,
      people: people,
      weeklyBudget: weeklyBudget,
      currency: currency,
      goal: goal,
      restrictions: restrictions,
    );
    return _runPipeline(
      mode: ScanMode.pantry,
      prompt: prompt,
      imageBytes: imageBytes,
      currency: currency,
    );
  }

  /// Foto de un plato o, con [packaged], de un envoltorio o paquete (lee la
  /// etiqueta nutricional). [notes] es la descripción del usuario y afina la estimación.
  Future<AlacenaAnalysisResult> analyzeMealPlate({
    Uint8List? imageBytes,
    String notes = '',
    String currency = 'MXN',
    bool packaged = false,
  }) {
    final prompt = packaged ? _buildPackagePrompt(notes: notes) : _buildMealPrompt(notes: notes);
    return _runPipeline(
      mode: ScanMode.meal,
      prompt: prompt,
      imageBytes: imageBytes,
      currency: currency,
      packaged: packaged,
    );
  }

  Future<AlacenaAnalysisResult> _runPipeline({
    required ScanMode mode,
    required String prompt,
    required Uint8List? imageBytes,
    required String currency,
    bool packaged = false,
  }) async {
    _isProcessing = true;
    _lastError = null;
    _steps = [
      PipelineStep(
        id: 'vision',
        title: mode == ScanMode.pantry
            ? 'Agente Alacena'
            : 'Agente Visión Nutricional',
        subtitle: mode == ScanMode.pantry
            ? 'Detectando ingredientes de tu alacena...'
            : packaged
                ? 'Leyendo la etiqueta y los ingredientes del paquete...'
                : 'Identificando alimentos y porciones del plato...',
        status: PipelineStepStatus.working,
      ),
      const PipelineStep(
        id: 'nutrition',
        title: 'Agente Nutricionista',
        subtitle: 'Calculando calorías, macros y recetas',
      ),
      const PipelineStep(
        id: 'shopping',
        title: 'Agente Compras y Hábitos',
        subtitle: 'Armando lista de compras y consejos',
      ),
    ];
    notifyListeners();

    try {
      final rawOutput = await _executeInference(
        prompt: prompt,
        imageBytes: imageBytes,
      );

      _setStepStatus(0, PipelineStepStatus.done);
      _setStepStatus(1, PipelineStepStatus.working);

      AlacenaAnalysisResult result;
      if (rawOutput != null) {
        final parsed = AlacenaAnalysisResult.tryExtractJsonObject(rawOutput.$1);
        if (parsed != null) {
          result = AlacenaAnalysisResult.fromJson(
            parsed..['isPackage'] = packaged,
            mode: mode,
            engineUsed: rawOutput.$2,
          );
        } else {
          _lastError = 'La IA no devolvió JSON válido; se usó respaldo demo.';
          result = AlacenaAnalysisResult.mock(
            mode: mode,
            currency: currency,
            engineUsed: '${rawOutput.$2} (fallback demo)',
            packaged: packaged,
          );
        }
      } else {
        result = AlacenaAnalysisResult.mock(
          mode: mode,
          currency: currency,
          packaged: packaged,
        );
      }

      _setStepStatus(1, PipelineStepStatus.done);
      _setStepStatus(2, PipelineStepStatus.working);
      await Future<void>.delayed(const Duration(milliseconds: 220));
      _setStepStatus(2, PipelineStepStatus.done);

      _lastResult = result;
      await _persistResult(result);
      return result;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  Future<(String, String)?> _executeInference({
    required String prompt,
    required Uint8List? imageBytes,
  }) async {
    switch (config.mode) {
      case AiMode.cactusLocal:
        return _tryLocalCactus(prompt, imageBytes);
      case AiMode.geminiCloud:
        return _tryGemini(prompt, imageBytes);
      case AiMode.groqCloud:
        return _tryGroq(prompt, imageBytes);
      case AiMode.ollamaLocal:
        return _tryOllama(prompt, imageBytes);
      case AiMode.auto:
        if (_localAi.isSupported && _localAi.isModelLoaded) {
          final local = await _tryLocalCactus(prompt, imageBytes);
          if (local != null) return local;
        }
        if (config.geminiApiKey.isNotEmpty) {
          final gemini = await _tryGemini(prompt, imageBytes);
          if (gemini != null) return gemini;
        }
        if (config.groqApiKey.isNotEmpty) {
          final groq = await _tryGroq(prompt, imageBytes);
          if (groq != null) return groq;
        }
        return null;
    }
  }

  Future<(String, String)?> _tryLocalCactus(
    String prompt,
    Uint8List? imageBytes,
  ) async {
    if (!_localAi.isSupported || !_localAi.isModelLoaded) return null;
    try {
      final text = await _localAi.analyze(prompt: prompt, imageBytes: imageBytes);
      return (text, 'Local Cactus (${_localAi.loadedModelSlug ?? 'on-device'})');
    } catch (e) {
      _lastError = 'Cactus local falló: $e';
      return null;
    }
  }

  Future<(String, String)?> _tryGemini(
    String prompt,
    Uint8List? imageBytes,
  ) async {
    if (config.geminiApiKey.isEmpty) return null;
    // Fotos: el Gemini Pro más nuevo (estima mejor porciones y grasas); si falla, Flash.
    if (imageBytes != null) {
      final pro = await _proModel();
      if (pro != null) {
        try {
          final text = await _cloudAi.analyzeWithGemini(
            apiKey: config.geminiApiKey,
            prompt: prompt,
            imageBytes: imageBytes,
            model: pro,
            timeout: const Duration(seconds: 90),
          );
          return (text, pro);
        } catch (e) {
          _lastError = 'Gemini Pro falló, se usó Flash: $e';
        }
      }
    }
    try {
      final text = await _cloudAi.analyzeWithGemini(
        apiKey: config.geminiApiKey,
        prompt: prompt,
        imageBytes: imageBytes,
      );
      return (text, 'Gemini 2.5 Flash');
    } catch (e) {
      _lastError = 'Gemini falló: $e';
      return null;
    }
  }

  /// Gemini Pro más nuevo disponible para la clave (se pregunta una vez).
  String? _proFor;
  String? _proCached;

  Future<String?> _proModel() async {
    final key = config.geminiApiKey;
    if (_proFor == key) return _proCached;
    try {
      _proCached = CloudAiClient.pickProModel(await _cloudAi.listGeminiModels(key));
      _proFor = key;
      return _proCached;
    } catch (_) {
      return null; // sin lista (red): esta vez Flash, se reintenta en la próxima
    }
  }

  Future<(String, String)?> _tryGroq(
    String prompt,
    Uint8List? imageBytes,
  ) async {
    if (config.groqApiKey.isEmpty) return null;
    try {
      final text = await _cloudAi.analyzeWithGroq(
        apiKey: config.groqApiKey,
        prompt: prompt,
        imageBytes: imageBytes,
      );
      return (text, 'Groq Vision');
    } catch (e) {
      _lastError = 'Groq falló: $e';
      return null;
    }
  }

  Future<(String, String)?> _tryOllama(
    String prompt,
    Uint8List? imageBytes,
  ) async {
    try {
      final text = await _cloudAi.analyzeWithOllama(
        baseUrl: config.ollamaBaseUrl,
        model: config.ollamaModel,
        prompt: prompt,
        imageBytes: imageBytes,
      );
      return (text, 'Ollama (${config.ollamaModel})');
    } catch (e) {
      _lastError = 'Ollama falló: $e';
      return null;
    }
  }

  void _setStepStatus(int index, PipelineStepStatus status) {
    if (index < 0 || index >= _steps.length) return;
    final copy = List<PipelineStep>.from(_steps);
    copy[index] = copy[index].copyWith(status: status);
    _steps = copy;
    notifyListeners();
  }

  Future<void> _persistResult(AlacenaAnalysisResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'mode': result.mode.name,
      'engineUsed': result.engineUsed,
      'usedFallback': result.usedFallback,
      'summaryTitle': result.summaryTitle,
      'ingredients': result.ingredients.map((e) => e.toJson()).toList(),
      'meals': result.meals.map((e) => e.toJson()).toList(),
      'shoppingList': result.shoppingList.map((e) => e.toJson()).toList(),
      'tips': result.tips,
      'dailyNutrition': result.dailyNutrition.toJson(),
      'currency': result.currency,
      'estimatedShoppingCost': result.estimatedShoppingCost,
      if (result.confidence != null) 'confidence': result.confidence,
      'assumptions': result.assumptions,
    };
    await prefs.setString(_lastResultKey, jsonEncode(payload));
  }

  String _buildPantryPrompt({
    required String notes,
    required int people,
    required double weeklyBudget,
    required String currency,
    required String goal,
    required List<String> restrictions,
  }) {
    return '''
Eres un equipo experto en nutrición y cocina casera.
Analiza la foto de la alacena/heladera (y las notas: "$notes") para $people personas, presupuesto semanal $weeklyBudget $currency, objetivo "$goal", restricciones: ${restrictions.isEmpty ? 'ninguna' : restrictions.join(', ')}.

Responde ÚNICAMENTE con un JSON válido con esta estructura exacta:
{
  "summaryTitle": "Resumen corto del plan",
  "ingredients": [{"name": "Tomate", "quantity": "3 unidades"}],
  "meals": [
    {
      "day": "Día 1",
      "mealType": "Almuerzo",
      "name": "Nombre del plato",
      "minutes": 20,
      "usesHomeIngredients": true,
      "nutrition": {"kcal": 520, "proteinGrams": 28, "carbsGrams": 54, "fatGrams": 16, "utilizationScore": 92, "grade": "A"},
      "ingredients": ["ingrediente 1"],
      "steps": ["paso 1"]
    }
  ],
  "shoppingList": [{"name": "Cebolla", "quantity": "2 unidades", "aisle": "Verdulería", "estimatedPrice": 20}],
  "tips": ["Consejo práctico 1"],
  "dailyNutrition": {"kcal": 1850, "proteinGrams": 110, "carbsGrams": 200, "fatGrams": 60, "utilizationScore": 90, "grade": "A"},
  "currency": "$currency",
  "estimatedShoppingCost": 120
}
''';
  }

  String _buildPackagePrompt({required String notes}) {
    final description = notes.trim().isEmpty
        ? 'El usuario no agregó descripción.'
        : 'Descripción del usuario (úsala como dato confiable, por ejemplo cuánto va a comer o qué producto es): "$notes".';
    return '''
Eres un nutricionista experto en leer envoltorios y paquetes de alimentos.
$description

Pasos: 1) identifica el producto y la marca; 2) si se ve la tabla nutricional, LEE sus valores tal cual (no los inventes) y respeta la porción que indica; 3) si no se ve la tabla, estima por tipo de producto y baja la confianza; 4) lee la lista de ingredientes si se ve; 5) anota avisos de la etiqueta (octógonos o leyendas como "Exceso en azúcares", "Exceso en sodio", "Exceso en grasas saturadas", "Contiene edulcorantes", "Contiene cafeína") y alérgenos.
Los números de "dailyNutrition" son POR PORCIÓN de la etiqueta (no por 100 g ni por todo el paquete). Usa enteros.

Responde ÚNICAMENTE con un JSON válido con esta estructura exacta:
{
  "summaryTitle": "Producto y marca",
  "confidence": "alta | media | baja",
  "servingSize": "3 galletitas (28 g)",
  "servingsPerPackage": 8,
  "warnings": ["Exceso en azúcares"],
  "assumptions": ["La tabla nutricional se leyó de la foto", "Porción según la etiqueta"],
  "ingredients": [{"name": "Harina de trigo"}, {"name": "Azúcar"}],
  "meals": [],
  "shoppingList": [],
  "tips": ["Consejo breve sobre conservar el producto o una alternativa más saludable"],
  "dailyNutrition": {"kcal": 130, "proteinGrams": 2, "carbsGrams": 20, "fatGrams": 5, "fiberGrams": 1, "sugarGrams": 7, "saturatedFatGrams": 2, "sodiumMg": 95, "cholesterolMg": 0, "utilizationScore": 60, "grade": "C"},
  "currency": "MXN",
  "estimatedShoppingCost": 0
}
"servingsPerPackage" es null si no se sabe. "grade" es la calidad nutricional: A+, A, B o C (C o menos si tiene muchos azúcares, sodio o grasas saturadas).
''';
  }

  String _buildMealPrompt({required String notes}) {
    final description = notes.trim().isEmpty
        ? 'El usuario no agregó descripción: estima solo con la foto y baja la confianza si hay dudas.'
        : 'Descripción del usuario (tómala como dato confiable y úsala para corregir lo que no se ve bien en la foto: '
            'cantidades, aceite, salsas, ingredientes ocultos, tamaño de porción): "$notes".';
    return '''
Eres un nutricionista experto en estimar comidas a partir de fotos.
$description

Pasos:
1) Identifica cada alimento del plato, incluida la forma de cocción (frito, a la plancha, hervido, al horno).
2) Estima su porción en gramos con referencias de tamaño: un plato llano mide unos 26 cm, un tenedor unos 19 cm, una cuchara sopera unos 15 cm; la palma de una mano adulta equivale a unos 100 g de carne y un puño a 1 taza (unos 150 g de arroz o pasta cocidos).
3) Las porciones grandes se suelen subestimar: si dudas entre dos tamaños, elige el mayor. Un plato lleno de pasta o arroz rara vez tiene menos de 250 g.
4) Cuenta las grasas que no se ven: frito, milanesa, salteado o a la plancha lleva aceite (al menos 1 cucharada, unas 120 kcal, por porción), salvo que el usuario diga lo contrario. Suma salsas, aderezos, queso y manteca visibles.
5) Calcula calorías y nutrientes de CADA alimento con valores de tablas estándar (como USDA) por gramo y suma el total. Comprueba que kcal ≈ 4×proteína + 4×carbohidratos + 9×grasa.
6) Anota tus supuestos (porciones en gramos y el aceite que sumaste).
Todos los números son para el plato completo tal como se ve, no por 100 g. Usa enteros.

Responde ÚNICAMENTE con un JSON válido con esta estructura exacta:
{
  "summaryTitle": "Nombre del plato detectado",
  "confidence": "alta | media | baja",
  "assumptions": ["Porción de arroz: 1 taza (180 g)", "Se usó 1 cucharada de aceite para cocinar"],
  "ingredients": [{"name": "Pollo", "quantity": "150 g", "kcal": 248}],
  "meals": [
    {
      "day": "Hoy",
      "mealType": "Almuerzo",
      "name": "Nombre del plato",
      "minutes": 15,
      "usesHomeIngredients": true,
      "nutrition": {"kcal": 540, "proteinGrams": 38, "carbsGrams": 52, "fatGrams": 16, "fiberGrams": 6, "sugarGrams": 5, "saturatedFatGrams": 3, "sodiumMg": 420, "cholesterolMg": 90, "utilizationScore": 90, "grade": "A"},
      "ingredients": ["150 g pollo"],
      "steps": ["Observación nutricional 1"]
    }
  ],
  "shoppingList": [],
  "tips": ["Consejo para mejorar este plato"],
  "dailyNutrition": {"kcal": 540, "proteinGrams": 38, "carbsGrams": 52, "fatGrams": 16, "fiberGrams": 6, "sugarGrams": 5, "saturatedFatGrams": 3, "sodiumMg": 420, "cholesterolMg": 90, "utilizationScore": 90, "grade": "A"},
  "currency": "MXN",
  "estimatedShoppingCost": 0
}
"mealType" debe ser Desayuno, Almuerzo, Snack o Cena según el tipo de plato. "grade" es la calidad nutricional: A+, A, B o C.
''';
  }

  @override
  void dispose() {
    _localAi.dispose();
    super.dispose();
  }
}
