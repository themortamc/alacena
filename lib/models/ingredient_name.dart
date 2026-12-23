/// Normalización de nombres de ingredientes para poder comparar
/// "Tomates", "tomate" y "Jitomate" como el mismo insumo.
abstract final class IngredientName {
  static const Map<String, String> _accents = {
    'á': 'a', 'à': 'a', 'ä': 'a', 'â': 'a',
    'é': 'e', 'è': 'e', 'ë': 'e', 'ê': 'e',
    'í': 'i', 'ì': 'i', 'ï': 'i', 'î': 'i',
    'ó': 'o', 'ò': 'o', 'ö': 'o', 'ô': 'o',
    'ú': 'u', 'ù': 'u', 'ü': 'u', 'û': 'u',
    'ñ': 'n',
  };

  /// Sinónimos regionales → nombre canónico (ya normalizados).
  static const Map<String, String> _synonyms = {
    'aguacate': 'palta',
    'patata': 'papa',
    'jitomate': 'tomate',
    'frejol': 'frijol',
    'poroto': 'frijol',
    'maiz': 'choclo',
    'elote': 'choclo',
    'chile': 'aji',
    'guisante': 'arveja',
    'chicharo': 'arveja',
    'judia verde': 'vainita',
    'ejote': 'vainita',
    'calabaza': 'zapallo',
    'melocoton': 'durazno',
    'frutilla': 'fresa',
    'carne picada': 'carne molida',
    'cebollin': 'cebolla china',
    'cebolla de verdeo': 'cebolla china',
    'fideos': 'tallarin',
    'spaghetti': 'tallarin',
    'espagueti': 'tallarin',
    'pasta': 'tallarin',
    'queso fresco': 'queso',
    'pechuga de pollo': 'pollo',
    'huevo de gallina': 'huevo',
  };

  /// Minúsculas, sin tildes, sin espacios repetidos y con sinónimos resueltos.
  static String normalize(String raw) {
    final lower = raw.trim().toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_accents[char] ?? char);
    }
    final cleaned = buffer
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return _synonyms[cleaned] ?? _synonyms[_singular(cleaned)] ?? cleaned;
  }

  /// Variantes singulares/plurales simples para comparar.
  static Set<String> variants(String raw) {
    final n = normalize(raw);
    final result = <String>{n};
    final singular = _singular(n);
    result.add(singular);
    result.add(_synonyms[singular] ?? singular);
    return result;
  }

  /// true si ambos nombres representan el mismo ingrediente.
  static bool sameIngredient(String a, String b) =>
      variants(a).intersection(variants(b)).isNotEmpty;

  static String _singular(String word) {
    // Se singulariza solo la primera palabra ("tomates cherry" → "tomate cherry").
    final parts = word.split(' ');
    final first = parts.first;
    String singular = first;
    if (first.length > 4 && first.endsWith('es') && !first.endsWith('ces')) {
      final withoutEs = first.substring(0, first.length - 2);
      // "limones" → "limon", "tomates" → "tomate" (ver abajo).
      singular = _endsWithConsonant(withoutEs) && !withoutEs.endsWith('t')
          ? withoutEs
          : first.substring(0, first.length - 1);
    } else if (first.length > 4 && first.endsWith('ces')) {
      singular = '${first.substring(0, first.length - 3)}z'; // nueces → nuez
    } else if (first.length > 3 && first.endsWith('s')) {
      singular = first.substring(0, first.length - 1);
    }
    parts[0] = singular;
    return parts.join(' ');
  }

  static bool _endsWithConsonant(String w) =>
      w.isNotEmpty && !'aeiou'.contains(w[w.length - 1]);

  /// Primera letra en mayúscula, para mostrar.
  static String display(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return t;
    return t[0].toUpperCase() + t.substring(1);
  }
}
