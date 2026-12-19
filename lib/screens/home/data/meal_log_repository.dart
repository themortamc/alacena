import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/models.dart';

/// Comidas registradas por día.
abstract class MealLogRepository {
  Future<List<MealEntry>> mealsFor(DateTime day);

  /// Registra una comida (por ejemplo, un plato escaneado).
  Future<void> add(MealEntry entry);

  /// Borra una comida registrada. Las de ejemplo no se pueden borrar.
  Future<void> remove(String id);
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Comidas en memoria (pruebas).
class MockMealLogRepository implements MealLogRepository {
  final _added = <MealEntry>[];

  @override
  Future<List<MealEntry>> mealsFor(DateTime day) async =>
      _added.where((m) => _sameDay(m.eatenAt, day)).toList();

  @override
  Future<void> add(MealEntry entry) async => _added.add(entry);

  @override
  Future<void> remove(String id) async => _added.removeWhere((m) => m.id == id);
}

/// Comidas guardadas en el dispositivo.
class LocalMealLogRepository implements MealLogRepository {
  static const _key = 'alacena_meals_v1';

  Future<List<MealEntry>> _read() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return [];
      return [
        for (final e in jsonDecode(raw) as List<dynamic>) _fromJson(e as Map<String, dynamic>),
      ];
    } catch (_) {
      return []; // dato corrupto: se empieza de cero
    }
  }

  @override
  Future<List<MealEntry>> mealsFor(DateTime day) async {
    final saved = (await _read()).where((m) => _sameDay(m.eatenAt, day)).toList();
    return saved..sort((a, b) => a.eatenAt.compareTo(b.eatenAt));
  }

  /// Leer-modificar-escribir en fila: dos borrados seguidos no se pisan.
  Future<void> _queue = Future.value();

  Future<void> _update(void Function(List<MealEntry>) change) {
    final next = _queue.then((_) async {
      final all = await _read();
      change(all);
      await _write(all);
    });
    _queue = next.catchError((_) {});
    return next;
  }

  @override
  Future<void> add(MealEntry entry) => _update((all) => all.add(entry));

  @override
  Future<void> remove(String id) => _update((all) => all.removeWhere((m) => m.id == id));

  Future<void> _write(List<MealEntry> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode([for (final m in all) _toJson(m)]));
  }

  static Map<String, dynamic> _toJson(MealEntry m) => {
        'id': m.id,
        'name': m.name,
        'type': m.type.name,
        'emoji': m.emoji,
        'eatenAt': m.eatenAt.toIso8601String(),
        'kcal': m.macros.kcal,
        'protein': m.macros.protein,
        'carbs': m.macros.carbs,
        'fat': m.macros.fat,
      };

  static MealEntry _fromJson(Map<String, dynamic> j) => MealEntry(
        id: j['id'] as String,
        name: j['name'] as String,
        type: MealType.values.firstWhere((t) => t.name == j['type'], orElse: () => MealType.lunch),
        emoji: j['emoji'] as String? ?? '🍽️',
        eatenAt: DateTime.parse(j['eatenAt'] as String),
        macros: Macros(
          kcal: (j['kcal'] as num).toInt(),
          protein: (j['protein'] as num).toInt(),
          carbs: (j['carbs'] as num).toInt(),
          fat: (j['fat'] as num).toInt(),
        ),
      );
}
