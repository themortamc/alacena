import 'package:alacena/screens/home/domain/adaptive_tdee.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final today = DateTime(2026, 12, 19);
  DateTime day(int ago) => today.subtract(Duration(days: ago));

  /// Persona con gasto real [tdee] que come [eats] y registra [logged] por día.
  /// Pesadas cada 3 días con ruido de agua de ±0,4 kg.
  ({Map<DateTime, double> weights, Map<DateTime, int> intake}) simulate({
    int tdee = 2500,
    int eats = 2000,
    int? logged,
    int days = 21,
    bool skipLogs = false,
  }) {
    const noise = [0.4, -0.3, 0.1, -0.4, 0.3, 0.0, -0.2, 0.4];
    final weights = <DateTime, double>{};
    final intake = <DateTime, int>{};
    for (var i = days; i >= 0; i--) {
      final elapsed = days - i;
      if (elapsed % 3 == 0) {
        weights[day(i)] = 80 - elapsed * (tdee - eats) / 7700 + noise[(elapsed ~/ 3) % noise.length];
      }
      if (!(skipLogs && i.isEven)) intake[day(i)] = logged ?? eats;
    }
    return (weights: weights, intake: intake);
  }

  test('déficit de 500 kcal: el gasto sale cerca de 2.500 pese al ruido de la balanza', () {
    final s = simulate();
    final e = AdaptiveTdee.estimate(weights: s.weights, intake: s.intake, today: today)!;
    expect(e.kcal, closeTo(2500, 150));
    expect(e.weeklyChangeKg, closeTo(-0.45, 0.15));
    expect(e.avgIntake, 2000);
  });

  test('si las fotos subestiman un 20 %, la meta sugerida lo compensa', () {
    // Come 2.000 de verdad pero registra 1.600.
    final s = simulate(logged: 1600);
    final e = AdaptiveTdee.estimate(weights: s.weights, intake: s.intake, today: today)!;
    // Gasto "en unidades de la app" ≈ 2.100; la meta (−20 %) es ~1.680
    // registradas = ~2.100 reales, un déficit real cercano al 20 % de 2.500.
    expect(e.kcal, closeTo(2100, 150));
    expect(e.cutKcal, closeTo(1680, 130));
  });

  test('peso estable: el gasto es lo que come', () {
    final s = simulate(tdee: 2200, eats: 2200);
    final e = AdaptiveTdee.estimate(weights: s.weights, intake: s.intake, today: today)!;
    expect(e.kcal, closeTo(2200, 150));
  });

  test('dice qué falta antes de estimar', () {
    expect(AdaptiveTdee.missing(weights: {day(0): 80, day(2): 80}, intake: {}, today: today), TdeeMissing.weighIns);
    expect(
      AdaptiveTdee.missing(weights: {day(10): 80, day(5): 80, day(0): 80}, intake: {}, today: today),
      TdeeMissing.span,
    );
    final half = simulate(skipLogs: true); // registra solo la mitad de los días
    expect(AdaptiveTdee.missing(weights: half.weights, intake: half.intake, today: today), TdeeMissing.loggedDays);
    expect(AdaptiveTdee.estimate(weights: half.weights, intake: half.intake, today: today), isNull);
  });

  test('las pesadas de hace más de 4 semanas no cuentan', () {
    final s = simulate();
    final old = {day(60): 95.0, day(45): 92.0, ...s.weights};
    final e = AdaptiveTdee.estimate(weights: old, intake: s.intake, today: today)!;
    expect(e.kcal, closeTo(2500, 150));
    expect(AdaptiveTdee.spanDays(old, today), 21);
  });

  test('datos absurdos (pesada mal cargada) no dan un número', () {
    final s = simulate();
    s.weights[day(0)] = 8; // 8 kg en vez de 78
    expect(AdaptiveTdee.estimate(weights: s.weights, intake: s.intake, today: today), isNull);
  });
}
