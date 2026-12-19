/// Gasto real estimado a partir de lo que registraste y de cómo cambió tu
/// peso (estilo MacroFactor). Absorbe el error sistemático de las
/// estimaciones por foto: si la IA subestima un 20 %, el gasto calculado
/// también sale un 20 % más bajo y la meta sugerida lo compensa.
class TdeeEstimate {
  const TdeeEstimate({
    required this.kcal,
    required this.weeklyChangeKg,
    required this.avgIntake,
  });

  /// Gasto diario estimado.
  final int kcal;

  /// Cambio de peso por semana según la tendencia (negativo = bajando).
  final double weeklyChangeKg;

  /// Promedio de lo registrado en los días con comidas.
  final int avgIntake;

  /// Meta para definición: el mismo −20 % que usa la calculadora.
  int get cutKcal => (kcal * 0.8 / 10).round() * 10;
}

/// Qué falta para poder estimar (null en [AdaptiveTdee.missing] = nada).
enum TdeeMissing { weighIns, span, loggedDays }

class AdaptiveTdee {
  AdaptiveTdee._();

  /// kcal por kg de peso corporal perdido o ganado (mezcla de grasa y agua).
  static const kcalPerKg = 7700;
  static const window = 28;
  static const minSpanDays = 14;
  static const minWeighIns = 3;
  static const minLoggedShare = 0.6;

  /// [weights] y [intake] por día (sin hora). Solo se usan los últimos
  /// [window] días hasta [today].
  static TdeeEstimate? estimate({
    required Map<DateTime, double> weights,
    required Map<DateTime, int> intake,
    required DateTime today,
  }) {
    if (missing(weights: weights, intake: intake, today: today) != null) return null;
    final w = _inWindow(weights, today);
    final first = w.first.key;
    final last = w.last.key;

    // Tendencia por mínimos cuadrados: el peso diario sube y baja por agua,
    // la pendiente de todas las pesadas es mucho más estable que primero-último.
    final xs = [for (final e in w) e.key.difference(first).inDays.toDouble()];
    final ys = [for (final e in w) e.value];
    final mx = xs.reduce((a, b) => a + b) / xs.length;
    final my = ys.reduce((a, b) => a + b) / ys.length;
    var num = 0.0, den = 0.0;
    for (var i = 0; i < xs.length; i++) {
      num += (xs[i] - mx) * (ys[i] - my);
      den += (xs[i] - mx) * (xs[i] - mx);
    }
    final slopePerDay = num / den;

    final logged = _loggedBetween(intake, first, last);
    final avg = logged.reduce((a, b) => a + b) / logged.length;
    final tdee = avg - slopePerDay * kcalPerKg;
    // Fuera de rango humano = datos incoherentes (pesadas mal cargadas, días a medio registrar).
    if (tdee < 1200 || tdee > 5000) return null;
    return TdeeEstimate(
      kcal: (tdee / 10).round() * 10,
      weeklyChangeKg: slopePerDay * 7,
      avgIntake: avg.round(),
    );
  }

  static TdeeMissing? missing({
    required Map<DateTime, double> weights,
    required Map<DateTime, int> intake,
    required DateTime today,
  }) {
    final w = _inWindow(weights, today);
    if (w.length < minWeighIns) return TdeeMissing.weighIns;
    final span = w.last.key.difference(w.first.key).inDays;
    if (span < minSpanDays) return TdeeMissing.span;
    final logged = _loggedBetween(intake, w.first.key, w.last.key);
    if (logged.length < (span + 1) * minLoggedShare) return TdeeMissing.loggedDays;
    return null;
  }

  /// Días de datos que ya juntaste (para mostrar el avance hacia [minSpanDays]).
  static int spanDays(Map<DateTime, double> weights, DateTime today) {
    final w = _inWindow(weights, today);
    return w.length < 2 ? 0 : w.last.key.difference(w.first.key).inDays;
  }

  static List<MapEntry<DateTime, double>> _inWindow(Map<DateTime, double> weights, DateTime today) {
    final from = today.subtract(const Duration(days: window - 1));
    return weights.entries.where((e) => !e.key.isBefore(from) && !e.key.isAfter(today)).toList()
      ..sort((a, b) => a.key.compareTo(b.key));
  }

  static List<int> _loggedBetween(Map<DateTime, int> intake, DateTime from, DateTime to) => [
        for (final e in intake.entries)
          if (e.value > 0 && !e.key.isBefore(from) && !e.key.isAfter(to)) e.value,
      ];
}
