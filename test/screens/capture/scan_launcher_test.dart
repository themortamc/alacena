import 'dart:typed_data';

import 'package:alacena/screens/capture/capture.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Inicio falso con el botón flotante, como lo pondría Natanael.
Widget _home(ValueChanged<AlacenaAnalysisResult> onResult) {
  return ChangeNotifierProvider<AiOrchestratorService>.value(
    value: AiOrchestratorService(
      config: AiConfigService(),
      localAi: _NoLocalAi(),
    ),
    child: MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: const Center(child: Text('Inicio')),
        floatingActionButton: ScanFab(onResult: onResult),
      ),
    ),
  );
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2700);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('el botón de cámara muestra las dos opciones', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_home((_) {}));

    await tester.tap(find.byKey(const Key('scan-fab')));
    await tester.pumpAndSettle();

    expect(find.text('Escanear alacena'), findsOneWidget);
    expect(find.text('Escanear plato'), findsOneWidget);
  });

  testWidgets('cerrar la hoja sin elegir no abre la captura', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_home((_) {}));

    await tester.tap(find.byKey(const Key('scan-fab')));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(200, 40)); // fuera de la hoja
    await tester.pumpAndSettle();

    expect(find.text('Escanear alacena'), findsNothing);
    expect(find.byType(CaptureScreen), findsNothing);
  });

  testWidgets('Escanear alacena abre la captura con el formulario',
      (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_home((_) {}));

    await tester.tap(find.byKey(const Key('scan-fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-option-pantry')));
    await tester.pumpAndSettle();

    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('Personas'), findsOneWidget);
  });

  testWidgets('Escanear plato abre la captura en modo Plato', (tester) async {
    _phoneSize(tester);
    await tester.pumpWidget(_home((_) {}));

    await tester.tap(find.byKey(const Key('scan-fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-option-meal')));
    await tester.pumpAndSettle();

    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(find.text('Personas'), findsNothing);
    expect(find.text('Describe el plato'), findsOneWidget);
  });

  testWidgets('Ver resultado vuelve a Inicio y entrega el resultado',
      (tester) async {
    _phoneSize(tester);
    AlacenaAnalysisResult? delivered;
    await tester.pumpWidget(_home((r) => delivered = r));

    await tester.tap(find.byKey(const Key('scan-fab')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-option-meal')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('capture-notes')),
      'pollo con arroz',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('capture-analyze')));

    // Transición a Progreso, arranque del análisis y mínimo visible.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Ver resultado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver resultado'));
    await tester.pumpAndSettle();

    expect(delivered, isNotNull);
    expect(delivered!.mode, ScanMode.meal);
    expect(find.byType(CaptureScreen), findsNothing);
    expect(find.byType(ProgressScreen), findsNothing);
    expect(find.text('Inicio'), findsOneWidget);
  });
}
