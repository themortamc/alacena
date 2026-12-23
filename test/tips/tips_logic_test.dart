import 'package:flutter_test/flutter_test.dart';
import 'package:alacena/screens/tips/tips_logic.dart';
import 'package:alacena/screens/tips/tips_models.dart';
import 'package:alacena/services/services.dart';

AlacenaAnalysisResult _result({
  List<DetectedIngredient> ingredients = const [],
  List<String> tips = const [],
  int kcal = 0,
  double kg = 0,
}) =>
    AlacenaAnalysisResult(
      mode: ScanMode.pantry,
      engineUsed: 'test',
      usedFallback: true,
      summaryTitle: 't',
      ingredients: ingredients,
      meals: const [],
      shoppingList: const [],
      zeroWasteTips: tips,
      dailyNutrition: NutritionSummary(
        kcal: kcal,
        proteinGrams: 0,
        carbsGrams: 0,
        fatGrams: 0,
      ),
      wasteAvoidedKg: kg,
      currency: 'MXN',
      estimatedShoppingCost: 0,
    );

void main() {
  group('buildTipsSummary', () {
    test('devuelve los tres anillos con el orden y valores del mock pantry', () {
      final summary = buildTipsSummary(
        AlacenaAnalysisResult.mock(mode: ScanMode.pantry),
      );

      expect(summary.headline, 'Aprovechas 5 de 5 ingredientes');
      expect(summary.rings, hasLength(3));
      expect(summary.rings.map((ring) => ring.kind), [
        RingKind.aprovechados,
        RingKind.meta,
        RingKind.ahorro,
      ]);
      expect(summary.rings.map((ring) => ring.valueText), [
        '5 de 5',
        '1850 kcal',
        '1.6 kg',
      ]);
      expect(summary.rings.map((ring) => ring.progress), [1.0, 0.925, 0.8]);
    });

    test('muestra anillo sin datos y limita kcal por encima de la meta', () {
      final summary = buildTipsSummary(_result(kcal: 3000));

      expect(summary.headline, 'Aún no hay ingredientes para aprovechar');
      expect(summary.rings, hasLength(3));
      expect(summary.rings.first.progress, 0);
      expect(summary.rings.first.valueText, 'Sin datos');
      expect(summary.rings[1].progress, 1.0);
    });

    test('ordena tips alta, media y baja y usa ids completos del mock', () {
      final summary = buildTipsSummary(
        AlacenaAnalysisResult.mock(mode: ScanMode.pantry),
      );

      expect(summary.tips.map((tip) => tip.urgency), [
        TipUrgency.media,
        TipUrgency.media,
        TipUrgency.baja,
        TipUrgency.baja,
      ]);
      expect(summary.tips.map((tip) => tip.id), [
        'exp:espinaca-fresca',
        'exp:tomates',
        'tip:prioriza-la-espinaca-y-los-tomates-en-los-primer',
        'tip:cocina-una-porcion-extra-de-arroz-el-dia-1-para',
      ]);
    });

    test('limita a ocho tips y deja los de urgencia alta antes que media', () {
      final summary = buildTipsSummary(_result(
        ingredients: [
          for (var index = 0; index < 10; index++)
            DetectedIngredient(
              name: 'Ingrediente $index',
              quantity: '1 unidad',
              expiresInDays: index % 5 - 1,
            ),
        ],
      ));

      expect(summary.tips, hasLength(8));
      expect(
        summary.tips.take(6).every(
              (tip) => tip.urgency == TipUrgency.alta,
            ),
        isTrue,
      );
      expect(
        summary.tips.skip(6).every(
              (tip) => tip.urgency == TipUrgency.media,
            ),
        isTrue,
      );
    });

    test('considera de urgencia media el ingrediente que vence en tres días', () {
      final summary = buildTipsSummary(_result(ingredients: const [
        DetectedIngredient(name: 'Vencido', quantity: '1', expiresInDays: -1),
        DetectedIngredient(name: 'Hoy', quantity: '1', expiresInDays: 0),
        DetectedIngredient(name: 'Pronto', quantity: '1', expiresInDays: 3),
      ]));

      expect(summary.tips.map((tip) => tip.urgency), [
        TipUrgency.alta,
        TipUrgency.alta,
        TipUrgency.media,
      ]);
    });
  });
}
