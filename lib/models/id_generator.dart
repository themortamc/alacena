/// Genera ids únicos locales sin dependencias externas.
abstract final class IdGenerator {
  static int _counter = 0;

  static String next([String prefix = 'id']) {
    _counter = (_counter + 1) % 1000000;
    return '${prefix}_${DateTime.now().microsecondsSinceEpoch}_$_counter';
  }
}
