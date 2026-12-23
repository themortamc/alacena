import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:alacena/screens/capture/capture.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// IA local falsa: no soportada, así el orquestador usa el resultado demo.
class _NoLocalAi implements LocalAiClient {
  @override
  bool get isSupported => false;
  @override
  bool get isModelLoaded => false;
  @override
  String? get loadedModelSlug => null;
  @override
  Future<List<LocalModelInfo>> listAvailableModels() async => const [];
  @override
  Future<void> downloadAndInit({
    required String modelSlug,
    LocalModelProgress? onProgress,
  }) async {}
  @override
  Future<String> analyze({
    required String prompt,
    Uint8List? imageBytes,
    int maxTokens = 512,
  }) async =>
      throw UnsupportedError('sin IA local');
  @override
  void dispose() {}
}

/// PNG válido de 1×1 px.
final Uint8List _pngPixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

AiOrchestratorService _demoAi() =>
    AiOrchestratorService(config: AiConfigService(), localAi: _NoLocalAi());

Widget _wrap(AiOrchestratorService ai, Widget child) {
  return ChangeNotifierProvider<AiOrchestratorService>.value(
    value: ai,
    child: MaterialApp(theme: AppTheme.light, home: child),
  );
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2700);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

bool _analyzeEnabled(WidgetTester tester) {
  final button = find.descendant(
    of: find.byKey(const Key('capture-analyze')),
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  return tester.widget<ButtonStyleButton>(button).enabled;
}

/// Escribe en un campo de la lista, desplazándola si quedó fuera de pantalla.
Future<void> _enter(WidgetTester tester, String key, String text) async {
  final field = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    field,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.enterText(field, text);
}

/// Abre "Ajustar mi plan" (empieza cerrado).
Future<void> _openPlan(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('capture-plan-toggle')));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Analizar se activa solo con foto o nota', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(_demoAi(), CaptureScreen(onResult: (_) {})),
    );

    expect(_analyzeEnabled(tester), isFalse);

    await _enter(tester, 'capture-notes', 'arroz, huevos y espinaca');
    await tester.pump();
    expect(_analyzeEnabled(tester), isTrue);
  });

  testWidgets('cancelar la galería no activa Analizar', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(
        _demoAi(),
        CaptureScreen(onResult: (_) {}, pickImage: (_) async => null),
      ),
    );

    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();
    expect(_analyzeEnabled(tester), isFalse);
  });

  testWidgets('una foto elegida activa Analizar y se puede quitar',
      (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(
        _demoAi(),
        CaptureScreen(onResult: (_) {}, pickImage: (_) async => _pngPixel),
      ),
    );

    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();
    expect(_analyzeEnabled(tester), isTrue);

    await tester.tap(find.byTooltip('Quitar foto'));
    await tester.pumpAndSettle();
    expect(_analyzeEnabled(tester), isFalse);
  });

  testWidgets('modo Plato oculta el formulario de la semana', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(_demoAi(), CaptureScreen(onResult: (_) {})),
    );
    expect(find.text('Personas'), findsNothing);
    await _openPlan(tester);
    expect(find.text('Personas'), findsOneWidget);

    await tester.tap(find.text('Plato'));
    await tester.pumpAndSettle();
    expect(find.text('Personas'), findsNothing);
    expect(find.text('Presupuesto semanal'), findsNothing);
  });

  testWidgets('presupuesto vacío bloquea Analizar en modo Alacena', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(_demoAi(), CaptureScreen(onResult: (_) {})),
    );
    await _enter(tester, 'capture-notes', 'arroz');
    await _openPlan(tester);
    await _enter(tester, 'capture-budget', '');
    await tester.pump();

    expect(find.text('Ingresa un monto mayor a 0'), findsOneWidget);
    expect(_analyzeEnabled(tester), isFalse);
  });

  testWidgets('progreso muestra agentes, resultado demo y entrega el resultado',
      (tester) async {
    _phoneSize(tester);
    AlacenaAnalysisResult? delivered;
    await tester.pumpWidget(
      _wrap(
        _demoAi(),
        ProgressScreen(
          request: const CaptureRequest(mode: ScanMode.pantry, notes: 'arroz'),
          onResult: (r) => delivered = r,
        ),
      ),
    );

    expect(find.text('Agente Nutricionista'), findsOneWidget);

    // Arranca el análisis (post-frame) y espera el mínimo visible.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('¡Listo!'), findsOneWidget);
    expect(find.byKey(const Key('progress-demo-badge')), findsOneWidget);

    await tester.ensureVisible(find.text('Ver resultado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver resultado'));
    await tester.pump();

    expect(delivered, isNotNull);
    expect(delivered!.mode, ScanMode.pantry);
  });

  testWidgets('chip rápido rellena la nota y activa Analizar con IA',
      (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(
      _wrap(_demoAi(), CaptureScreen(onResult: (_) {})),
    );
    await tester.pumpAndSettle();

    expect(_analyzeEnabled(tester), isFalse);
    await tester.tap(find.text('Arroz, huevos y espinaca'));
    await tester.pumpAndSettle();

    expect(_analyzeEnabled(tester), isTrue);
  });

  testWidgets('tocar el recuadro vacío de foto abre la cámara y muestra Foto lista',
      (tester) async {
    _phoneSize(tester);
    ImageSource? requestedSource;
    await tester.pumpWidget(
      _wrap(
        _demoAi(),
        CaptureScreen(
          onResult: (_) {},
          pickImage: (source) async {
            requestedSource = source;
            return _pngPixel;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Toca para agregar una foto'));
    await tester.pumpAndSettle();

    expect(requestedSource, ImageSource.camera);
    expect(find.text('Foto lista'), findsOneWidget);
    expect(_analyzeEnabled(tester), isTrue);
  });

  testWidgets('botón Cámara abre cámara y botón Galería abre galería',
      (tester) async {
    _phoneSize(tester);
    final sources = <ImageSource>[];
    await tester.pumpWidget(
      _wrap(
        _demoAi(),
        CaptureScreen(
          onResult: (_) {},
          pickImage: (source) async {
            sources.add(source);
            return _pngPixel;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Cámara'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();

    expect(sources, [ImageSource.camera, ImageSource.gallery]);
  });

  testWidgets('con autoCamera abre la cámara al entrar; si se cancela queda la pantalla',
      (tester) async {
    _phoneSize(tester);
    final sources = <ImageSource>[];
    Uint8List? photo;
    Widget screen(Key key) => _wrap(
          _demoAi(),
          CaptureScreen(
            key: key,
            autoCamera: true,
            initialMode: ScanMode.meal,
            lockMode: true,
            onResult: (_) {},
            pickImage: (source) async {
              sources.add(source);
              return photo;
            },
          ),
        );
    await tester.pumpWidget(screen(const Key('a')));
    await tester.pumpAndSettle();
    expect(sources, [ImageSource.camera]); // no insiste
    expect(_analyzeEnabled(tester), isFalse);
    expect(find.text('Galería'), findsOneWidget);

    // Con foto va directo al análisis.
    photo = _pngPixel;
    await tester.pumpWidget(screen(const Key('b')));
    await tester.pumpAndSettle();
    expect(sources, hasLength(2));
    expect(find.byType(ProgressScreen), findsOneWidget);
  });

  testWidgets('CaptureScreen se renderiza limpia en modo oscuro',
      (tester) async {
    _phoneSize(tester);
    AppColors.dark = true;
    addTearDown(() => AppColors.dark = false);

    await tester.pumpWidget(
      ChangeNotifierProvider<AiOrchestratorService>.value(
        value: _demoAi(),
        child: MaterialApp(
          theme: AppTheme.build(),
          home: CaptureScreen(
            onResult: (_) {},
            pickImage: (_) async => _pngPixel,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Galería'));
    await tester.pumpAndSettle();
    expect(find.text('Foto lista'), findsOneWidget);

  });

  testWidgets('ProgressScreen en modo Plato muestra % con miniatura aparte y auto-avanza',
      (tester) async {
    _phoneSize(tester);
    AlacenaAnalysisResult? delivered;
    await tester.pumpWidget(
      _wrap(
        _demoAi(),
        ProgressScreen(
          request: CaptureRequest(
            mode: ScanMode.meal,
            imageBytes: _pngPixel,
            notes: 'bowl de pollo',
          ),
          onResult: (r) => delivered = r,
        ),
      ),
    );

    await tester.pump();
    expect(find.byKey(const Key('progress-photo-thumb')), findsOneWidget);
    expect(find.byKey(const Key('progress-percent')), findsOneWidget);
    expect(find.text('Calidad y recomendaciones'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('3 de 3 listos'), findsOneWidget);
    expect(delivered, isNotNull);
    expect(delivered!.mode, ScanMode.meal);
  });

  testWidgets('Plato: la foto arranca sola y el detalle escrito mientras piensa entra en el cálculo', (tester) async {
    _phoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final prompts = <String>[];
    final replies = <Completer<http.Response>>[];
    final config = AiConfigService();
    await tester.runAsync(() => config.update(mode: AiMode.geminiCloud, geminiApiKey: 'k'));
    final ai = AiOrchestratorService(
      config: config,
      localAi: _NoLocalAi(),
      cloudAi: CloudAiClient(httpClient: MockClient((req) {
        prompts.add(utf8.decode(req.bodyBytes));
        replies.add(Completer());
        return replies.last.future;
      })),
    );
    http.Response reply(int grams) {
      final meal = jsonEncode({
        'kind': 'plato',
        'title': 'Milanesa',
        'items': [
          {'name': 'Milanesa', 'grams': grams, 'kcal': 200, 'protein': 20, 'carbs': 10, 'fat': 8},
        ],
      });
      final body = {
        'candidates': [
          {
            'content': {
              'parts': [
                {'text': meal},
              ],
            },
          },
        ],
      };
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    }

    AlacenaAnalysisResult? delivered;
    CaptureRequest? sent;
    await tester.pumpWidget(_wrap(
      ai,
      CaptureScreen(
        autoCamera: true,
        lockMode: true,
        initialMode: ScanMode.meal,
        pickImage: (_) async => _pngPixel,
        onResult: (_) {},
        onResultWithRequest: (r, q) => (delivered, sent) = (r, q),
      ),
    ));
    Future<void> wait(int seconds) async {
      for (var i = 0; i < seconds * 4; i++) {
        await tester.pump(const Duration(milliseconds: 250));
      }
    }

    // Sin tocar "Analizar": la foto ya salió para la IA.
    await wait(2);
    expect(prompts, hasLength(1));
    expect(prompts.single, contains('no agregó descripción'));

    // La primera respuesta llega mientras escribe: ni pasa al resultado ni se muestra.
    await tester.enterText(find.byKey(const Key('progress-detail')), 'son 2, al horno');
    replies.first.complete(reply(100));
    await wait(4);
    expect(delivered, isNull);
    expect(find.textContaining('200 kcal'), findsNothing);

    await tester.tap(find.byKey(const Key('progress-use-detail')));
    await wait(1);
    expect(prompts, hasLength(2));
    expect(prompts.last, contains('son 2, al horno'));
    expect(prompts.last, contains(base64Encode(_pngPixel))); // con la misma foto
    replies.last.complete(reply(300));
    await wait(4);
    expect(delivered!.dailyNutrition.kcal, 600);
    expect(sent!.notes, 'son 2, al horno'); // queda guardado con la comida
  });

  testWidgets('ProgressScreen muestra hallazgos reales y se renderiza en modo oscuro',
      (tester) async {
    _phoneSize(tester);
    AppColors.dark = true;
    addTearDown(() => AppColors.dark = false);

    await tester.pumpWidget(
      ChangeNotifierProvider<AiOrchestratorService>.value(
        value: _demoAi(),
        child: MaterialApp(
          theme: AppTheme.build(),
          home: ProgressScreen(
            request: const CaptureRequest(
              mode: ScanMode.pantry,
              notes: 'espinaca y huevos',
              people: 2,
            ),
            onResult: (_) {},
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('3 de 3 listos'), findsOneWidget);
    expect(find.textContaining('identificad'), findsOneWidget);
    expect(find.textContaining('kcal/día'), findsOneWidget);
    expect(find.byKey(const Key('progress-primary-action')), findsOneWidget);
  });
}
