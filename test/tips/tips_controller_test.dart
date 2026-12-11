import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:alacena/screens/tips/tips_controller.dart';
import 'package:alacena/screens/tips/tips_logic.dart';
import 'package:alacena/screens/tips/tips_store.dart';
import 'package:alacena/services/services.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('TipsController', () {
    late DateTime now;
    late TipsController controller;

    setUp(() {
      now = DateTime(2026, 12, 10);
      controller = TipsController(store: const TipsStore(), clock: () => now);
    });

    tearDown(() => controller.dispose());

    test('persiste el toggle de un tip', () async {
      await controller.load();
      controller.updateResult(AlacenaAnalysisResult.mock(mode: ScanMode.pantry));
      final id = controller.summary!.tips.first.id;

      await controller.toggleTip(id);
      expect(
        controller.summary!.tips.firstWhere((tip) => tip.id == id).done,
        isTrue,
      );

      final restored = TipsController(
        store: const TipsStore(),
        clock: () => now,
      );
      addTearDown(restored.dispose);
      await restored.load();
      restored.updateResult(AlacenaAnalysisResult.mock(mode: ScanMode.pantry));
      expect(
        restored.summary!.tips.firstWhere((tip) => tip.id == id).done,
        isTrue,
      );
    });

    test('markChallengeToday es idempotente el mismo día', () async {
      var notifications = 0;
      controller.addListener(() => notifications++);
      final id = defaultChallenges().last.id;
      await controller.markChallengeToday(id);
      final afterFirst = notifications;
      await controller.markChallengeToday(id);

      expect(controller.challenges.last.progress, 1);
      expect(notifications, afterFirst);
    });

    test('mantiene racha al día siguiente y la reinicia tras saltar un día',
        () async {
      final id = defaultChallenges().last.id;
      now = DateTime(2026, 12, 31);
      await controller.markChallengeToday(id);
      now = DateTime(2027, 1, 1);
      await controller.markChallengeToday(id);
      final challenge = controller.challenges.last;
      expect(challenge.streak, 2);

      now = DateTime(2027, 1, 3);
      await controller.markChallengeToday(id);
      expect(controller.challenges.last.streak, 1);
      expect(controller.challenges.last.progress, 3);
    });

    test('completa el reto y permite resetearlo', () async {
      final challenge = defaultChallenges().first;
      for (var day = 0; day < challenge.target; day++) {
        now = DateTime(2026, 12, 10 + day);
        await controller.markChallengeToday(challenge.id);
      }
      expect(controller.challenges.first.completed, isTrue);
      now = DateTime(2026, 12, 20);
      await controller.markChallengeToday(challenge.id);
      expect(controller.challenges.first.progress, challenge.target);

      await controller.resetChallenge(challenge.id);
      expect(controller.challenges.first.progress, 0);
      expect(controller.challenges.first.streak, 0);
    });

    test('updateResult null notifica y la misma instancia no notifica', () async {
      var notifications = 0;
      controller.addListener(() => notifications++);
      final result = AlacenaAnalysisResult.mock(mode: ScanMode.pantry);
      controller.updateResult(result);
      final afterInitial = notifications;
      controller.updateResult(result);

      expect(controller.summary, isNotNull);
      expect(notifications, afterInitial);
      controller.updateResult(null);
      expect(controller.summary, isNull);
      expect(notifications, afterInitial + 1);
    });
  });
}
