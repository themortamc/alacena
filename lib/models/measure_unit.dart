/// Unidades de medida soportadas para insumos y recetas.
enum MeasureUnit {
  unit('u', 'unidad', 'unidades'),
  gram('g', 'gramo', 'gramos'),
  kilogram('kg', 'kilo', 'kilos'),
  milliliter('ml', 'mililitro', 'mililitros'),
  liter('l', 'litro', 'litros'),
  pack('paq', 'paquete', 'paquetes');

  const MeasureUnit(this.symbol, this.singular, this.plural);

  final String symbol;
  final String singular;
  final String plural;

  /// Familia para conversiones: masa, volumen o conteo.
  String get family => switch (this) {
        MeasureUnit.gram || MeasureUnit.kilogram => 'mass',
        MeasureUnit.milliliter || MeasureUnit.liter => 'volume',
        MeasureUnit.unit => 'count',
        MeasureUnit.pack => 'pack',
      };

  /// Factor para llevar a la unidad base de su familia (g, ml, u).
  double get toBase => switch (this) {
        MeasureUnit.kilogram || MeasureUnit.liter => 1000,
        _ => 1,
      };

  bool isCompatibleWith(MeasureUnit other) => family == other.family;

  /// Convierte [value] expresado en esta unidad a [target].
  double convert(double value, MeasureUnit target) {
    assert(isCompatibleWith(target));
    return value * toBase / target.toBase;
  }

  String format(double value) {
    final rounded = value == value.roundToDouble()
        ? value.toInt().toString()
        : value.toStringAsFixed(1);
    if (this == MeasureUnit.unit) {
      return '$rounded ${value == 1 ? singular : plural}';
    }
    return '$rounded $symbol';
  }

  static MeasureUnit fromName(String? name) => MeasureUnit.values.firstWhere(
        (u) => u.name == name,
        orElse: () => MeasureUnit.unit,
      );

  /// Intenta reconocer la unidad en un texto libre ("2 kg", "500 gramos").
  static MeasureUnit? parse(String raw) {
    final t = raw.toLowerCase();
    if (RegExp(r'\b(kg|kilo|kilos|kilogramos?)\b').hasMatch(t)) {
      return MeasureUnit.kilogram;
    }
    if (RegExp(r'\b(g|gr|gramos?)\b').hasMatch(t)) return MeasureUnit.gram;
    if (RegExp(r'\b(ml|mililitros?)\b').hasMatch(t)) {
      return MeasureUnit.milliliter;
    }
    if (RegExp(r'\b(l|lt|litros?)\b').hasMatch(t)) return MeasureUnit.liter;
    if (RegExp(r'\b(paq|paquetes?|bolsas?|cajas?)\b').hasMatch(t)) {
      return MeasureUnit.pack;
    }
    if (RegExp(r'\b(u|unidad|unidades|und)\b').hasMatch(t)) {
      return MeasureUnit.unit;
    }
    return null;
  }
}
