import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' show ClientException;
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_config_service.dart';
import 'cloud_ai_client.dart';
import 'local_ai/local_ai_client.dart';
import 'meal_estimate.dart';
import 'service_models.dart';

/// Orquestador principal de IA (Local Cactus + Gemini/Groq/Ollama + Fallback).
class AiOrchestratorService extends ChangeNotifier {
  AiOrchestratorService({
    required this.config,
    LocalAiClient? localAi,
    CloudAiClient? cloudAi,
    FoodFactsClient? foodFacts,
  })  : _localAi = localAi ?? createLocalAiClient(),
        _cloudAi = cloudAi ?? CloudAiClient(),
        _foodFacts = foodFacts ?? FoodFactsClient();

  static const _lastResultKey = 'alacena_last_result_v1';
  static const _correctionsKey = 'alacena_corrections_v1';

  /// Modelos gratis con una clave de AI Studio, del que mejor estima al
  /// respaldo. Se prueba el siguiente si uno está saturado o fue retirado.
  static const geminiModels = ['gemini-4-hydrogen', 'gemini-helium', 'gemini-3.8-flash', 'gemini-flash-latest'];

  final AiConfigService config;
  final LocalAiClient _localAi;
  final CloudAiClient _cloudAi;
  final FoodFactsClient _foodFacts;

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

  /// Foto de un plato o de un envoltorio: la IA detecta cuál es. [notes] es la
  /// descripción del usuario y afina la estimación.
  Future<AlacenaAnalysisResult> analyzeMealPlate({Uint8List? imageBytes, String notes = ''}) async {
    return _runPipeline(
      mode: ScanMode.meal,
      prompt: buildMealPrompt(notes: notes, corrections: await _corrections()),
      imageBytes: imageBytes,
      currency: 'ARS',
    );
  }

  Future<List<String>> _corrections() async =>
      (await SharedPreferences.getInstance()).getStringList(_correctionsKey) ?? const [];

  /// Guarda lo que el usuario corrigió de [meal] para las próximas fotos.
  Future<void> rememberCorrection(String meal, String detail) async {
    final all = [...await _corrections(), '$meal: $detail'];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_correctionsKey, all.length > 30 ? all.sublist(all.length - 30) : all);
  }

  Future<AlacenaAnalysisResult> _runPipeline({
    required ScanMode mode,
    required String prompt,
    required Uint8List? imageBytes,
    required String currency,
  }) async {
    _isProcessing = true;
    _lastError = null;
    _failure = null;
    _steps = [
      PipelineStep(
        id: 'vision',
        title: mode == ScanMode.pantry
            ? 'Agente Alacena'
            : 'Agente Visión Nutricional',
        subtitle: mode == ScanMode.pantry
            ? 'Detectando ingredientes de tu alacena...'
            : 'Identificando alimentos y porciones...',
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
        if (parsed == null) throw const AiFailure('La IA respondió algo que no entendimos. Intenta de nuevo.');
        if (mode == ScanMode.pantry) {
          result = AlacenaAnalysisResult.fromJson(parsed, mode: mode, engineUsed: rawOutput.$2);
        } else {
          final estimate = MealEstimate.tryParse(parsed);
          if (estimate == null || estimate.items.isEmpty) {
            throw const AiFailure('No encontramos comida en la foto. Prueba con otra o describe qué es.');
          }
          final product = estimate.isPackage && !estimate.labelRead
              ? await _foodFacts.find(barcode: estimate.barcode, brand: estimate.brand, title: estimate.title)
              : null;
          result = estimate.withProduct(product).toResult(rawOutput.$2);
        }
      } else if (config.hasCloudKey) {
        // Con clave cargada nunca se inventa un resultado de ejemplo.
        throw AiFailure(_failure ?? 'Revisa tu conexión e intenta de nuevo.');
      } else {
        result = AlacenaAnalysisResult.mock(mode: mode, currency: currency);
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
    for (final model in geminiModels) {
      try {
        final text = await _cloudAi.analyzeWithGemini(
          apiKey: config.geminiApiKey,
          prompt: prompt,
          imageBytes: imageBytes,
          model: model,
          // El alias "latest" puede apuntar a un modelo sin este ajuste.
          deepThinking: !model.endsWith('-latest'),
        );
        return (text, model);
      } on GeminiException catch (e) {
        _lastError = '$model falló: $e';
        if (e.badKey) {
          _failure = 'Google rechazó tu clave de Gemini. Revísala en Perfil.';
          return null;
        }
        _failure = e.status == 429
            ? 'Se agotó el uso gratis de Gemini por ahora. Intenta más tarde.'
            : 'Gemini está con problemas. Intenta en unos minutos.';
      } on ClientException catch (e) {
        _lastError = 'Sin conexión: $e';
        _failure = 'Revisa tu conexión e intenta de nuevo.';
        return null;
      } catch (e) {
        _lastError = '$model falló: $e'; // tardó demasiado o vino vacío: probar el siguiente
        _failure = 'Gemini tardó demasiado. Intenta de nuevo.';
      }
    }
    return null;
  }

  /// Por qué falló el último intento, en palabras para el usuario.
  String? _failure;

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

  @override
  void dispose() {
    _localAi.dispose();
    super.dispose();
  }
}
