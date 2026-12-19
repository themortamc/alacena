import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'service_models.dart';

/// Configuración de motores de IA (Cactus local, Gemini, Groq y Ollama).
class AiConfigService extends ChangeNotifier {
  static const _modeKey = 'alacena_ai_mode';
  static const _geminiKey = 'alacena_gemini_key';
  static const _groqKey = 'alacena_groq_key';
  static const _preciseKey = 'alacena_gemini_precise';
  static const _ollamaUrlKey = 'alacena_ollama_url';
  static const _ollamaModelKey = 'alacena_ollama_model';
  static const _cactusModelKey = 'alacena_cactus_model';

  static const _envGeminiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const _envGroqKey = String.fromEnvironment('GROQ_API_KEY');
  static const _envOllamaUrl = String.fromEnvironment(
    'OLLAMA_URL',
    defaultValue: 'http://localhost:11434',
  );

  /// Modelos recomendados para correr local en celulares gama baja (via Cactus).
  static const List<LocalModelInfo> recommendedLowEndModels = [
    LocalModelInfo(
      slug: 'lfm2-vl-450m',
      name: 'LFM2-VL 450M (Visión)',
      sizeMb: 450,
      supportsVision: true,
      description: 'Ideal para analizar fotos de alacena/platos offline en gama baja.',
    ),
    LocalModelInfo(
      slug: 'gemma3-270m',
      name: 'Gemma 3 270M',
      sizeMb: 270,
      supportsVision: false,
      description: 'Ultraligero (~350 MB RAM) para recetas y consejos nutricionales sin red.',
    ),
    LocalModelInfo(
      slug: 'qwen3-0.6',
      name: 'Qwen 3 0.6B',
      sizeMb: 420,
      supportsVision: false,
      description: 'Buen balance en español para estructurar listas y menús locales.',
    ),
  ];

  AiMode _mode = AiMode.auto;
  String _geminiApiKey = _envGeminiKey;
  String _groqApiKey = _envGroqKey;
  String _ollamaBaseUrl = _envOllamaUrl;
  String _ollamaModel = 'qwen3.5:4b';
  String _cactusModelSlug = 'lfm2-vl-450m';

  bool _precise = false;

  AiMode get mode => _mode;

  /// Modo preciso: Gemini Pro para las fotos (más exacto, tarda más).
  bool get precise => _precise;
  String get geminiApiKey => _geminiApiKey;
  String get groqApiKey => _groqApiKey;
  String get ollamaBaseUrl => _ollamaBaseUrl;
  String get ollamaModel => _ollamaModel;
  String get cactusModelSlug => _cactusModelSlug;

  bool get hasCloudKey =>
      _geminiApiKey.trim().isNotEmpty || _groqApiKey.trim().isNotEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeName = prefs.getString(_modeKey);
    if (modeName != null) {
      _mode = AiMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => AiMode.auto,
      );
    }

    _precise = prefs.getBool(_preciseKey) ?? false;
    final savedGemini = prefs.getString(_geminiKey);
    if (savedGemini != null && savedGemini.isNotEmpty) {
      _geminiApiKey = savedGemini;
    }

    final savedGroq = prefs.getString(_groqKey);
    if (savedGroq != null && savedGroq.isNotEmpty) {
      _groqApiKey = savedGroq;
    }

    _ollamaBaseUrl = prefs.getString(_ollamaUrlKey) ?? _envOllamaUrl;
    _ollamaModel = prefs.getString(_ollamaModelKey) ?? 'qwen3.5:4b';
    _cactusModelSlug = prefs.getString(_cactusModelKey) ?? 'lfm2-vl-450m';
    notifyListeners();
  }

  Future<void> update({
    AiMode? mode,
    String? geminiApiKey,
    String? groqApiKey,
    String? ollamaBaseUrl,
    String? ollamaModel,
    String? cactusModelSlug,
    bool? precise,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (precise != null) {
      _precise = precise;
      await prefs.setBool(_preciseKey, precise);
    }
    if (mode != null) {
      _mode = mode;
      await prefs.setString(_modeKey, mode.name);
    }
    if (geminiApiKey != null) {
      _geminiApiKey = geminiApiKey.trim();
      await prefs.setString(_geminiKey, _geminiApiKey);
    }
    if (groqApiKey != null) {
      _groqApiKey = groqApiKey.trim();
      await prefs.setString(_groqKey, _groqApiKey);
    }
    if (ollamaBaseUrl != null) {
      _ollamaBaseUrl = ollamaBaseUrl.trim();
      await prefs.setString(_ollamaUrlKey, _ollamaBaseUrl);
    }
    if (ollamaModel != null) {
      _ollamaModel = ollamaModel.trim();
      await prefs.setString(_ollamaModelKey, _ollamaModel);
    }
    if (cactusModelSlug != null) {
      _cactusModelSlug = cactusModelSlug.trim();
      await prefs.setString(_cactusModelKey, _cactusModelSlug);
    }
    notifyListeners();
  }
}
