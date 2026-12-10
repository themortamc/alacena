import 'dart:io';
import 'dart:typed_data';

import 'package:cactus/cactus.dart';
import 'package:path_provider/path_provider.dart';

import '../ai_config_service.dart';
import '../service_models.dart';
import 'local_ai_interface.dart';

LocalAiClient createLocalAiClientImpl() => _CactusLocalAiClient();

class _CactusLocalAiClient implements LocalAiClient {
  final CactusLM _lm = CactusLM();
  String? _loadedSlug;

  @override
  bool get isSupported => Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  bool get isModelLoaded => _lm.isLoaded();

  @override
  String? get loadedModelSlug => _loadedSlug;

  @override
  Future<List<LocalModelInfo>> listAvailableModels() async {
    try {
      final remote = await _lm.getModels();
      if (remote.isEmpty) {
        return AiConfigService.recommendedLowEndModels;
      }
      final preferredOrder = {'lfm2-vl-450m', 'gemma3-270m', 'qwen3-0.6'};
      final mapped = remote
          .where((m) => m.sizeMb <= 1200 || preferredOrder.contains(m.slug))
          .map(
            (m) => LocalModelInfo(
              slug: m.slug,
              name: m.name,
              sizeMb: m.sizeMb,
              supportsVision: m.supportsVision,
              description: m.supportsVision
                  ? 'Visión + texto local (${m.sizeMb} MB)'
                  : 'Texto local ligero (${m.sizeMb} MB)',
              isDownloaded: m.isDownloaded,
            ),
          )
          .toList();
      return mapped.isEmpty ? AiConfigService.recommendedLowEndModels : mapped;
    } catch (_) {
      return AiConfigService.recommendedLowEndModels;
    }
  }

  @override
  Future<void> downloadAndInit({
    required String modelSlug,
    LocalModelProgress? onProgress,
  }) async {
    CactusConfig.isTelemetryEnabled = false;
    await _lm.downloadModel(
      model: modelSlug,
      downloadProcessCallback: onProgress,
    );
    await _lm.initializeModel(
      params: CactusInitParams(model: modelSlug, contextSize: 2048),
    );
    _loadedSlug = modelSlug;
  }

  @override
  Future<String> analyze({
    required String prompt,
    Uint8List? imageBytes,
    int maxTokens = 512,
  }) async {
    if (!isModelLoaded) {
      throw StateError('El modelo local aún no fue descargado/inicializado.');
    }

    File? tempFile;
    try {
      final images = <String>[];
      if (imageBytes != null && imageBytes.isNotEmpty) {
        final dir = await getTemporaryDirectory();
        tempFile = File(
          '${dir.path}/alacena_scan_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        await tempFile.writeAsBytes(imageBytes, flush: true);
        images.add(tempFile.path);
      }

      final result = await _lm.generateCompletion(
        messages: [
          ChatMessage(
            role: 'user',
            content: prompt,
            images: images,
          ),
        ],
        params: CactusCompletionParams(
          model: _loadedSlug,
          maxTokens: maxTokens,
          temperature: 0.2,
          completionMode: CompletionMode.local,
        ),
      );

      if (!result.success) {
        throw StateError('Cactus no pudo completar la inferencia.');
      }
      return result.response;
    } finally {
      if (tempFile != null && await tempFile.exists()) {
        await tempFile.delete();
      }
    }
  }

  @override
  void dispose() {
    _lm.unload();
    _loadedSlug = null;
  }
}
