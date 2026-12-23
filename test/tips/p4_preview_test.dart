import 'dart:io';
import 'dart:ui' as ui;

import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart';
import 'package:alacena/screens/tips/pet/widgets/accessory_thumb.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_view.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _capture(
  WidgetTester tester, {
  required bool dark,
  required String path,
}) async {
  AppColors.dark = dark;
  final key = GlobalKey();
  final pageColor = dark ? const Color(0xFF111412) : const Color(0xFFFFFFFF);
  final tileColor = dark ? const Color(0xFF1C201D) : const Color(0xFFFFFFFF);
  final border = dark ? const Color(0xFF353B36) : const Color(0xFFE6E1D6);

  Widget thumb(String id, double size) => Container(
    width: size + 16,
    height: size + 16,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: tileColor,
      border: Border.all(color: border),
      borderRadius: BorderRadius.circular(12),
    ),
    child: AccessoryThumb(accessoryId: id, size: size),
  );

  final ids = <String>[for (final a in kAccessoryCatalog) a.id];

  Widget pet(Map<AccessorySlot, String> equipped) => Container(
    width: 186,
    height: 186,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: dark ? const Color(0xFF151916) : const Color(0xFFF7F5F0),
      borderRadius: BorderRadius.circular(16),
    ),
    child: PetView(vitality: 72, equipped: equipped, size: 170, animate: false),
  );

  final wearables = <Map<AccessorySlot, String>>[
    <AccessorySlot, String>{AccessorySlot.head: 'chef_hat'},
    <AccessorySlot, String>{AccessorySlot.head: 'flower_crown'},
    <AccessorySlot, String>{AccessorySlot.face: 'sunglasses'},
    <AccessorySlot, String>{AccessorySlot.face: 'round_glasses'},
    <AccessorySlot, String>{AccessorySlot.neck: 'scarf'},
    <AccessorySlot, String>{AccessorySlot.neck: 'bow_tie'},
    <AccessorySlot, String>{AccessorySlot.background: 'garden'},
    <AccessorySlot, String>{AccessorySlot.background: 'confetti'},
    <AccessorySlot, String>{AccessorySlot.background: 'bg_kitchen'},
    <AccessorySlot, String>{
      AccessorySlot.head: 'chef_hat',
      AccessorySlot.face: 'round_glasses',
      AccessorySlot.neck: 'scarf',
      AccessorySlot.background: 'garden',
    },
    <AccessorySlot, String>{
      AccessorySlot.head: 'flower_crown',
      AccessorySlot.face: 'sunglasses',
      AccessorySlot.neck: 'bow_tie',
      AccessorySlot.background: 'confetti',
    },
  ];

  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: pageColor,
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: Container(
              width: 900,
              padding: const EdgeInsets.all(18),
              color: pageColor,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: <Widget>[
                      for (final id in ids) thumb(id, 56),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final id in ids) thumb(id, 120),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final equipped in wearables) pet(equipped),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final boundary =
      tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final image = await boundary.toImage(pixelRatio: 2);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  // Herramienta local de capturas (no comprueba nada): guarda PNG en una
  // carpeta de la PC de quien la escribió y se traba fuera de runAsync.
  // Se deja omitida; quítale el skip para generar las imágenes a mano.
  testWidgets('P4 preview light', skip: true, (tester) async {
    tester.view.physicalSize = const Size(1900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _capture(
      tester,
      dark: false,
      path: r'C:\Users\fherx\AppData\Local\Temp\opencode\p4_preview_light.png',
    );
  });

  testWidgets('P4 preview dark', skip: true, (tester) async {
    tester.view.physicalSize = const Size(1900, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _capture(
      tester,
      dark: true,
      path: r'C:\Users\fherx\AppData\Local\Temp\opencode\p4_preview_dark.png',
    );
  });
}
