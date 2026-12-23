/// Utilidades de formato del módulo de nutrición.
library;

/// Formatea 2962 como "2.962".
String formatThousands(int value) {
  final text = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) buffer.write('.');
    buffer.write(text[i]);
  }
  return value < 0 ? '-$buffer' : buffer.toString();
}

/// Redondea gramos para mostrarlos sin decimales innecesarios.
String formatGrams(double value) {
  if (value >= 10 || value == value.roundToDouble()) return value.round().toString();
  return value.toStringAsFixed(1);
}
