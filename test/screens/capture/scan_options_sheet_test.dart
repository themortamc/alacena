import 'package:alacena/screens/capture/capture.dart';
import 'package:alacena/screens/home/scan_launcher.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Abre la hoja desde un botón y guarda lo que devuelve.
class _Host extends StatelessWidget {
  const _Host({required this.onResult});

  final void Function(ScanKind?) onResult;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => onResult(await showScanOptionsSheet(context)),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );
  }
}

Future<List<ScanKind?>> _open(WidgetTester tester) async {
  final results = <ScanKind?>[];
  await tester.pumpWidget(_Host(onResult: results.add));
  await tester.tap(find.text('Abrir'));
  await tester.pumpAndSettle();
  return results;
}

const _expected = {
  'Foto de lo que vas a comer': ScanKind.mealPhoto,
  'Foto de un envoltorio o paquete': ScanKind.packagePhoto,
  'Foto de la alacena': ScanKind.pantryPhoto,
  'Foto del ticket de compra': ScanKind.receiptPhoto,
  'Elegir del catálogo': ScanKind.catalog,
};

void main() {
  tearDown(() => AppColors.dark = false);

  testWidgets('muestra título, las 5 opciones y Cancelar', (tester) async {
    await _open(tester);

    expect(find.text('¿Qué quieres escanear?'), findsOneWidget);
    expect(find.text('Tu comida o los insumos de tu despensa'), findsOneWidget);
    for (final label in _expected.keys) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Cancelar'), findsOneWidget);
  });

  testWidgets('cada opción devuelve su tipo de escaneo', (tester) async {
    for (final entry in _expected.entries) {
      final results = await _open(tester);
      await tester.ensureVisible(find.text(entry.key));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.key));
      await tester.pumpAndSettle();
      expect(results, [entry.value], reason: entry.key);
      expect(find.text('¿Qué quieres escanear?'), findsNothing);
    }
  });

  testWidgets('Cancelar y tocar afuera cierran sin elegir nada', (tester) async {
    var results = await _open(tester);
    await tester.ensureVisible(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(results, [null]);

    results = await _open(tester);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(results, [null]);
    expect(find.text('¿Qué quieres escanear?'), findsNothing);
  });

  testWidgets('cada opción se anuncia como botón', (tester) async {
    final semantics = tester.ensureSemantics();
    await _open(tester);
    expect(find.bySemanticsLabel('Foto de la alacena'), findsOneWidget);
    expect(find.bySemanticsLabel('Cancelar'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('funciona en modo oscuro y pantallas bajas sin desbordarse',
      (tester) async {
    AppColors.dark = true;
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 2; // 400 × 450 lógicos
    addTearDown(tester.view.reset);

    final results = await _open(tester);
    expect(tester.takeException(), isNull);
    await tester.dragUntilVisible(
      find.text('Cancelar'),
      find.byType(SingleChildScrollView),
      const Offset(0, -80),
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(results, [null]);
  });
}
