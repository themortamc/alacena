import 'dart:convert';

import 'package:alacena/main.dart';
import 'package:alacena/screens/capture/capture_screen.dart';
import 'package:alacena/screens/home/home_widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

void main() {
  final calls = <String>[];
  var cameraAsked = false;

  setUp(() {
    calls.clear();
    cameraAsked = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(HomeWidgetsSync.channel, (call) async {
      calls.add(call.method);
      if (call.method != 'takeCamera') return null;
      final asked = cameraAsked;
      cameraAsked = false;
      return asked;
    });
  });

  String today() => DateTime.now().toIso8601String().substring(0, 10);

  Future<void> start(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'alacena_profile_v1': '{"setupDone":true}',
      'alacena_weights_v1': '{"2026-12-01":66}',
    });
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AlacenaApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('deja las metas para los widgets y los redibuja al cambiar algo', (tester) async {
    await start(tester);
    final goals = jsonDecode((await SharedPreferences.getInstance()).getString(HomeWidgetsSync.goalsKey)!) as Map;
    expect(goals['kcal'], 2100);
    expect(goals['water'], 2300); // 35 ml × 66 kg
    expect(goals['kcalPerMinute'], closeTo(2.06, 0.01)); // 66 kg × 1,87 / 60
    calls.clear();
    await tester.tap(find.bySemanticsLabel('Agregar 10 minutos'));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, ['update']);
  });

  testWidgets('al volver a la app muestra lo que se sumó desde el widget', (tester) async {
    await start(tester);
    // El widget escribe directo en el almacenamiento, sin pasar por la app.
    await SharedPreferencesStorePlatform.instance.setValue('String', 'flutter.alacena_walking_v1', '{"${today()}":25}');
    await SharedPreferencesStorePlatform.instance.setValue('String', 'flutter.alacena_strength_v1', '{"${today()}":75}');
    expect(find.text('Caminata · 25 min'), findsNothing);
    for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused, AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.text('Caminata · 25 min'), findsOneWidget);
    expect(find.text('Fuerza 75 min'), findsOneWidget);
    // Sumar desde la app parte de lo que dejó el widget.
    await tester.tap(find.bySemanticsLabel('Agregar 10 minutos'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Caminata · 35 min'), findsOneWidget);
  });

  testWidgets('"foto" en el widget abre la cámara una sola vez', (tester) async {
    cameraAsked = true;
    await start(tester);
    expect(find.byType(CaptureScreen), findsOneWidget);
    expect(cameraAsked, isFalse);
  });
}
