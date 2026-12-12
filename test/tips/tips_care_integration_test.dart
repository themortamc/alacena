import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/tips_controller.dart';
import 'package:alacena/screens/tips/tips_store.dart';
import 'package:alacena/screens/tips/tips_logic.dart';
import 'package:alacena/services/services.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('solo las acciones de cuidado completadas emiten eventos', () async {
    var now = DateTime(2026, 12, 10);
    final events = <CareEvent>[];
    final controller = TipsController(
      store: const TipsStore(),
      clock: () => now,
      onCare: events.add,
    );
    addTearDown(controller.dispose);
    await controller.load();
    controller.updateResult(AlacenaAnalysisResult.mock(mode: ScanMode.pantry));

    final tipId = controller.summary!.tips.first.id;
    await controller.toggleTip(tipId);
    expect(events, hasLength(1));
    expect(events.first, isA<TipDoneCare>());
    await controller.toggleTip(tipId); // destildar no da puntos.
    expect(events, hasLength(1));

    final challengeId = defaultChallenges().first.id;
    await controller.markChallengeToday(challengeId);
    expect(events.last, isA<ChallengeDayCare>());
    final afterOne = events.length;
    await controller.markChallengeToday(challengeId); // no-op ese día.
    expect(events, hasLength(afterOne));

    now = DateTime(2026, 12, 11);
    await controller.markChallengeToday(challengeId);
    now = DateTime(2026, 12, 12);
    await controller.markChallengeToday(challengeId);
    expect(events.whereType<ChallengeCompletedCare>(), hasLength(1));
  });
}
