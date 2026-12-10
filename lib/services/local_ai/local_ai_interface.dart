import 'dart:typed_data';

import '../service_models.dart';

typedef LocalModelProgress = void Function(
  double? progress,
  String status,
  bool isError,
);

/// Contrato multiplataforma para inferencia local (Cactus en móvil, stub en Web).
abstract class LocalAiClient {
  bool get isSupported;
  bool get isModelLoaded;
  String? get loadedModelSlug;

  Future<List<LocalModelInfo>> listAvailableModels();

  Future<void> downloadAndInit({
    required String modelSlug,
    LocalModelProgress? onProgress,
  });

  Future<String> analyze({
    required String prompt,
    Uint8List? imageBytes,
    int maxTokens = 512,
  });

  void dispose();
}
