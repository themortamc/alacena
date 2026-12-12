import 'dart:convert';
import 'dart:typed_data';

import 'package:alacena/models/models.dart';
import 'package:alacena/screens/capture/capture.dart';
import 'package:alacena/screens/home/cubit/pantry_cubit.dart';
import 'package:alacena/screens/home/data/pantry_repository.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
import 'package:alacena/screens/home/home_providers.dart';
import 'package:alacena/screens/home/scan_launcher.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart' show ChangeNotifierProvider;
import 'package:shared_preferences/shared_preferences.dart';

/// IA local falsa. Sin [reply] no está soportada y el orquestador usa el
/// resultado demo; con [reply] responde ese JSON como si fuera la IA real.
class _FakeLocalAi implements LocalAiClient {
  _FakeLocalAi({this.reply});

  final String? reply;

  @override
  bool get isSupported => reply != null;
  @override
  bool get isModelLoaded => reply != null;
  @override
  String? get loadedModelSlug => reply == null ? null : 'fake';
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
      reply ?? (throw UnsupportedError('sin IA local'));
  @override
  void dispose() {}
}

void _phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1200, 2700);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ReviewScreen', () {
    testWidgets('corrige, quita y confirma solo lo que quedó', (tester) async {
      _phoneSize(tester);
      List<DetectedIngredient>? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ReviewScreen(
            items: const [
              DetectedIngredient(name: 'Espinca', quantity: '1 manojo', expiresInDays: 2),
              DetectedIngredient(name: 'Huevos', quantity: '6 piezas', expiresInDays: 14),
            ],
            onConfirm: (items) async => saved = items,
          ),
        ),
      );

      expect(find.text('Agregar 2 a mi despensa'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('review-name-0')), 'Espinaca');
      await tester.tap(find.byTooltip('Quitar Huevos'));
      await tester.pumpAndSettle();
      expect(find.text('Agregar 1 a mi despensa'), findsOneWidget);

      await tester.tap(find.byKey(const Key('review-confirm')));
      await tester.pumpAndSettle();

      expect(saved, hasLength(1));
      expect(saved!.single.name, 'Espinaca');
      expect(saved!.single.quantity, '1 manojo');
    });

    testWidgets('sin ingredientes no deja confirmar', (tester) async {
      _phoneSize(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ReviewScreen(items: const [], onConfirm: (_) async {}),
        ),
      );
      expect(find.byKey(const Key('review-empty-add')), findsOneWidget);
    });

    testWidgets('resultado de ejemplo: avisa y no deja guardar', (tester) async {
      _phoneSize(tester);
      var saved = false;
      var retook = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: ReviewScreen(
            items: const [DetectedIngredient(name: 'Arroz', quantity: '1 kg')],
            isDemoResult: true,
            onRetake: () => retook = true,
            onConfirm: (_) async => saved = true,
          ),
        ),
      );

      expect(find.byKey(const Key('review-demo-warning')), findsOneWidget);
      expect(find.byKey(const Key('review-confirm')), findsNothing);

      await tester.tap(find.byKey(const Key('review-demo-retake')));
      await tester.pump();
      expect(retook, isTrue);
      expect(saved, isFalse);
    });
  });

  /// Abre la cámara de alacena con el launcher real y llega a la revisión.
  Future<void> openPantryReview(
    WidgetTester tester,
    AiOrchestratorService ai,
    AiConfigService config,
  ) async {
    final pantryRepo = InMemoryPantryRepository();
    await tester.pumpWidget(
      ChangeNotifierProvider<AiOrchestratorService>.value(
        value: ai,
        child: HomeProviders(
          aiConfig: config,
          pantryRepository: pantryRepo,
          profileRepository: InMemoryProfileRepository(
            const ProfileSettings(householdSize: 4, demoData: false),
          ),
          scanLauncher: const CaptureScanLauncher(),
          child: MaterialApp(
            theme: AppTheme.light,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => context
                        .read<ScanLauncher>()
                        .launch(context, ScanKind.pantryPhoto),
                    child: const Text('Abrir cámara'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Abrir cámara'));
    await tester.pumpAndSettle();
    expect(find.text('Foto de tu alacena'), findsOneWidget);
    // El modo ya se eligió en la hoja de cámara: no hay selector.
    expect(find.text('Plato'), findsNothing);

    await tester.enterText(find.byKey(const Key('capture-notes')), 'arroz y huevos');
    await tester.pump();
    await tester.tap(find.byKey(const Key('capture-analyze')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Revisar ingredientes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Revisar ingredientes'));
    await tester.pumpAndSettle();
  }

  testWidgets(
      'CaptureScanLauncher: foto de alacena → revisión → despensa y vuelve',
      (tester) async {
    _phoneSize(tester);
    final config = AiConfigService();
    final ai = AiOrchestratorService(
      config: config,
      localAi: _FakeLocalAi(
        reply: jsonEncode({
          'summaryTitle': 'Tu alacena',
          'ingredients': [
            {'name': 'Arroz', 'quantity': '1 kg', 'expiresInDays': 180},
            {'name': 'Huevos', 'quantity': '12 piezas', 'expiresInDays': 14},
          ],
        }),
      ),
    );
    await openPantryReview(tester, ai, config);

    expect(find.byKey(const Key('review-demo-warning')), findsNothing);
    final confirm = find.byKey(const Key('review-confirm'));
    expect(confirm, findsOneWidget);
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // Volvió a la pantalla de origen y la despensa tiene lo confirmado.
    expect(find.text('Abrir cámara'), findsOneWidget);
    expect(find.textContaining('agregados a tu despensa'), findsOneWidget);
    final context = tester.element(find.text('Abrir cámara'));
    expect(
      context.read<PantryCubit>().state.items.map((i) => i.name),
      containsAll(['Arroz', 'Huevos']),
    );
    expect(
      context.read<PantryCubit>().state.items.every(
            (i) => i.source == PantrySource.photo,
          ),
      isTrue,
    );

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('CaptureScanLauncher: sin IA el ejemplo no llega a la despensa',
      (tester) async {
    _phoneSize(tester);
    final config = AiConfigService();
    final ai = AiOrchestratorService(config: config, localAi: _FakeLocalAi());
    await openPantryReview(tester, ai, config);

    expect(find.byKey(const Key('review-demo-warning')), findsOneWidget);
    expect(find.byKey(const Key('review-confirm')), findsNothing);

    // "Tomar otra foto" vuelve a la captura sin guardar nada.
    await tester.tap(find.byKey(const Key('review-demo-retake')));
    await tester.pumpAndSettle();
    expect(find.text('Foto de tu alacena'), findsOneWidget);
    final context = tester.element(find.text('Foto de tu alacena'));
    expect(context.read<PantryCubit>().state.items, isEmpty);
  });
}
