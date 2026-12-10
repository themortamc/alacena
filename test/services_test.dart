import 'dart:convert';
import 'dart:typed_data';

import 'package:alacena/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthService', () {
    test('permite registrar, cerrar sesión, loguear y restaurar sesión', () async {
      final auth = AuthService();
      final user = await auth.register(
        name: 'Ana',
        email: 'ana@example.com',
        password: 'secreta123',
      );

      expect(user.name, 'Ana');
      expect(auth.isAuthenticated, isTrue);
      expect(auth.isGuest, isFalse);

      await auth.logout();
      expect(auth.isAuthenticated, isFalse);

      await expectLater(
        auth.login(email: 'ana@example.com', password: 'mal'),
        throwsA(isA<AuthException>()),
      );

      final logged = await auth.login(
        email: 'ana@example.com',
        password: 'secreta123',
      );
      expect(logged.email, 'ana@example.com');

      final restored = AuthService();
      await restored.restoreSession();
      expect(restored.currentUser?.email, 'ana@example.com');
    });

    test('permite entrar en modo invitado en 1 clic', () async {
      final auth = AuthService();
      final guest = await auth.continueAsGuest();
      expect(guest.isGuest, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.isGuest, isTrue);
    });
  });

  group('AiConfigService', () {
    test('guarda y recupera configuración y expone modelos de gama baja', () async {
      expect(
        AiConfigService.recommendedLowEndModels.any((m) => m.slug == 'lfm2-vl-450m'),
        isTrue,
      );

      final config = AiConfigService();
      await config.update(
        mode: AiMode.geminiCloud,
        geminiApiKey: 'test-gemini-key',
        cactusModelSlug: 'gemma3-270m',
      );

      final reloaded = AiConfigService();
      await reloaded.load();
      expect(reloaded.mode, AiMode.geminiCloud);
      expect(reloaded.geminiApiKey, 'test-gemini-key');
      expect(reloaded.cactusModelSlug, 'gemma3-270m');
    });
  });

  group('AiOrchestratorService & CloudAiClient', () {
    test('devuelve resultado demo y actualiza pasos si no hay keys ni modelo local', () async {
      final config = AiConfigService();
      final orchestrator = AiOrchestratorService(config: config);

      final pantry = await orchestrator.analyzePantry(
        imageBytes: Uint8List.fromList([1, 2, 3]),
        currency: 'ARS',
      );
      expect(pantry.mode, ScanMode.pantry);
      expect(pantry.usedFallback, isTrue);
      expect(pantry.meals, isNotEmpty);
      expect(pantry.currency, 'ARS');
      expect(
        orchestrator.steps.every((s) => s.status == PipelineStepStatus.done),
        isTrue,
      );

      final meal = await orchestrator.analyzeMealPlate(
        imageBytes: Uint8List.fromList([4, 5, 6]),
      );
      expect(meal.mode, ScanMode.meal);
      expect(meal.dailyNutrition.kcal, greaterThan(0));
    });

    test('usa Gemini cuando hay key y parsea JSON envuelto en markdown', () async {
      final mockHttp = MockClient((request) async {
        expect(request.url.host, 'generativelanguage.googleapis.com');
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {
                      'text': '''```json
{
  "summaryTitle": "Plato detectado por Gemini",
  "ingredients": [{"name": "Palta", "quantity": "1/2"}],
  "meals": [],
  "shoppingList": [],
  "zeroWasteTips": ["Usa limón para que no se oxide la palta."],
  "dailyNutrition": {"kcal": 320, "proteinGrams": 12, "carbsGrams": 18, "fatGrams": 22, "utilizationScore": 95, "grade": "A+"},
  "wasteAvoidedKg": 0.5,
  "currency": "MXN",
  "estimatedShoppingCost": 0
}
```'''
                    }
                  ]
                }
              }
            ]
          }),
          200,
        );
      });

      final config = AiConfigService();
      await config.update(
        mode: AiMode.geminiCloud,
        geminiApiKey: 'fake-key',
      );
      final orchestrator = AiOrchestratorService(
        config: config,
        cloudAi: CloudAiClient(httpClient: mockHttp),
      );

      final result = await orchestrator.analyzeMealPlate(
        imageBytes: Uint8List.fromList([10, 20]),
      );
      expect(result.usedFallback, isFalse);
      expect(result.engineUsed, 'Gemini 2.5 Flash');
      expect(result.summaryTitle, 'Plato detectado por Gemini');
      expect(result.dailyNutrition.grade, 'A+');
    });
  });
}
