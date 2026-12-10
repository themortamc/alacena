import 'dart:typed_data';

import '../ai_config_service.dart';
import '../service_models.dart';
import 'local_ai_interface.dart';

LocalAiClient createLocalAiClientImpl() => _WebLocalAiStub();

class _WebLocalAiStub implements LocalAiClient {
  @override
  bool get isSupported => false;

  @override
  bool get isModelLoaded => false;

  @override
  String? get loadedModelSlug => null;

  @override
  Future<List<LocalModelInfo>> listAvailableModels() async {
    return AiConfigService.recommendedLowEndModels;
  }

  @override
  Future<void> downloadAndInit({
    required String modelSlug,
    LocalModelProgress? onProgress,
  }) async {
    throw UnsupportedError(
      'La IA local on-device (Cactus) solo corre en la app móvil; en Web se usa nube/Ollama.',
    );
  }

  @override
  Future<String> analyze({
    required String prompt,
    Uint8List? imageBytes,
    int maxTokens = 512,
  }) async {
    throw UnsupportedError('Cactus no está disponible en Flutter Web.');
  }

  @override
  void dispose() {}
}
