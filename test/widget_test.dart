import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:alacena/main.dart';

void main() {
  testWidgets('La app arranca en Inicio con la despensa de ejemplo', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const AlacenaApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.text('Inicio'), findsWidgets);
    expect(find.text('Tu despensa'), findsOneWidget);
    expect(find.text('¿Qué quieres cocinar?'), findsOneWidget);
  });
}
