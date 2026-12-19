/// Meta diaria de agua según el peso: 35 ml por kg (referencia EFSA para
/// adultos), en pasos de 50 ml y entre 1,5 y 5 litros. Sin peso, 2 litros.
abstract final class HydrationGoal {
  static const mlPerKg = 35;
  static const fallbackMl = 2000;

  static int forWeight(double? kg) {
    if (kg == null) return fallbackMl;
    final ml = (kg * mlPerKg / 50).round() * 50;
    return ml.clamp(1500, 5000);
  }
}
