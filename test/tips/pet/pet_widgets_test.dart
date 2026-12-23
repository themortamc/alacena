import 'package:flutter_test/flutter_test.dart';
import 'package:alacena/screens/tips/pet/pet_controller.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_store.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_hero_card.dart';
import 'package:alacena/screens/tips/pet/widgets/wardrobe_sheet.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('PetHeroCard cabe a 320 px y con texto ampliado', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 320,
                child: PetHeroCard(
                  name: 'Brote',
                  vitality: 72,
                  mood: PetMood.feliz,
                  message: '¡Qué bien! Tus pequeños cuidados me hacen crecer.',
                  streak: 3,
                  equipped: const {},
                  onOpenWardrobe: () {},
                  onRename: () {},
                  animate: false,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('el armario muestra la pista bloqueada y permite equipar', (tester) async {
    final controller = PetController(
      store: MemoryPetStore(PetState(lastCareDate: '2026-12-10')),
      clock: () => DateTime(2026, 12, 10),
    );
    await controller.load();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(),
        // Brote se anima sin fin en el armario; sin animaciones del sistema
        // se queda quieto y pumpAndSettle puede terminar.
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: FilledButton(
                onPressed: () => showWardrobe(context, controller),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Completa «3 días sin tirar comida»'), findsOneWidget);

    await controller.record(const ChallengeCompletedCare('sin-desperdicio-3'));
    await tester.pump();
    final hat = find.text('Gorro de chef');
    expect(hat, findsOneWidget);
    await tester.tap(find.ancestor(of: hat, matching: find.byType(InkWell)).first);
    await tester.pumpAndSettle();
    expect(controller.equippedIn(AccessorySlot.head), 'chef_hat');
  });
}
