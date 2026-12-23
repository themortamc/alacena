import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Cliente HTTP multiplataforma (Web + Android) para Gemini, Groq y Ollama.
class CloudAiClient {
  CloudAiClient({http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  final http.Client _http;

  Future<String> analyzeWithGemini({
    required String apiKey,
    required String prompt,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String model = 'gemini-2.5-flash',
  }) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
    );

    final parts = <Map<String, dynamic>>[
      {'text': prompt},
      if (imageBytes != null && imageBytes.isNotEmpty)
        {
          'inlineData': {
            'mimeType': mimeType,
            'data': base64Encode(imageBytes),
          },
        },
    ];

    final response = await _http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {'parts': parts},
            ],
            'generationConfig': {
              'temperature': 0.2,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? const [];
    if (candidates.isEmpty) {
      throw Exception('Gemini no devolvió respuesta.');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final outParts = content?['parts'] as List<dynamic>? ?? const [];
    final text = outParts
        .whereType<Map<String, dynamic>>()
        .map((p) => p['text']?.toString() ?? '')
        .join();
    if (text.trim().isEmpty) {
      throw Exception('Respuesta vacía de Gemini.');
    }
    return text;
  }

  Future<String> analyzeWithGroq({
    required String apiKey,
    required String prompt,
    Uint8List? imageBytes,
    String mimeType = 'image/jpeg',
    String model = 'meta-llama/llama-4-scout-17b-16e-instruct',
  }) async {
    final uri = Uri.parse('https://api.groq.com/openai/v1/chat/completions');

    final userContent = (imageBytes != null && imageBytes.isNotEmpty)
        ? [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {
                'url': 'data:$mimeType;base64,${base64Encode(imageBytes)}',
              },
            },
          ]
        : prompt;

    final response = await _http
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model,
            'temperature': 0.2,
            'response_format': {'type': 'json_object'},
            'messages': [
              {'role': 'user', 'content': userContent},
            ],
          }),
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Groq HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? const [];
    if (choices.isEmpty) {
      throw Exception('Groq no devolvió respuesta.');
    }
    final msg = choices.first['message'] as Map<String, dynamic>?;
    final text = msg?['content']?.toString() ?? '';
    if (text.trim().isEmpty) {
      throw Exception('Respuesta vacía de Groq.');
    }
    return text;
  }

  Future<String> analyzeWithOllama({
    required String baseUrl,
    required String model,
    required String prompt,
    Uint8List? imageBytes,
  }) async {
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$cleanBase/api/chat');

    final message = <String, dynamic>{
      'role': 'user',
      'content': prompt,
      if (imageBytes != null && imageBytes.isNotEmpty)
        'images': [base64Encode(imageBytes)],
    };

    final response = await _http
        .post(
          uri,
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode({
            'model': model,
            'stream': false,
            'format': 'json',
            'messages': [message],
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Ollama HTTP ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final msg = decoded['message'] as Map<String, dynamic>?;
    final text = msg?['content']?.toString() ?? '';
    if (text.trim().isEmpty) {
      throw Exception('Respuesta vacía de Ollama.');
    }
    return text;
  }
}
