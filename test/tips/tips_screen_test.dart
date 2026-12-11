import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:alacena/screens/tips/tips_screen.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:alacena/widgets/responsive_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('muestra el estado vacío y permite cargar el ejemplo',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const TipsScreen()),
    );
    await tester.pump();

    expect(find.text('Aún no hay análisis'), findsOneWidget);
    expect(find.text('Ver ejemplo'), findsOneWidget);
    await tester.tap(find.text('Ver ejemplo'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Tips para hoy'), findsOneWidget);
  });

  testWidgets('al tocar un tip cambia el contador exacto', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: TipsScreen(result: AlacenaAnalysisResult.mock(mode: ScanMode.pantry)),
    ));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('0 de 4 hechos'), findsOneWidget);
    final tip = find.text('Usa primero: Espinaca fresca');
    await tester.ensureVisible(tip);
    await tester.tap(tip);
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('1 de 4 hechos'), findsOneWidget);
  });

  for (final size in [const Size(360, 800), const Size(1280, 800)]) {
    testWidgets(
        'sin overflow a ${size.width}×${size.height} y envuelve en ResponsiveShell',
        (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.light,
        home: TipsScreen(result: AlacenaAnalysisResult.mock(mode: ScanMode.pantry)),
      ));
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byType(ResponsiveShell), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
