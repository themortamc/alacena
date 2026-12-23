import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/models.dart';

/// Comidas registradas por día.
abstract class MealLogRepository {
  Future<List<MealEntry>> mealsFor(DateTime day);

  /// Todas las comidas registradas, para poder repetirlas.
  Future<List<MealEntry>> all();

  /// Registra una comida (por ejemplo, un plato escaneado).
  Future<void> add(MealEntry entry);

  /// Borra una comida registrada.
  Future<void> remove(String id);

  /// kcal registradas por día entre [from] y [to] (solo días con comidas).
  Future<Map<DateTime, int>> dailyKcal(DateTime from, DateTime to);

  /// Pesadas por día (kg).
  Future<Map<DateTime, double>> weights();

  /// Guarda el peso de [day]; reemplaza el del mismo día.
  Future<void> setWeight(DateTime day, double kg);
}

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

Map<DateTime, int> _kcalByDay(Iterable<MealEntry> meals, DateTime from, DateTime to) {
  final out = <DateTime, int>{};
  for (final m in meals) {
    final d = _dayOf(m.eatenAt);
    if (d.isBefore(_dayOf(from)) || d.isAfter(_dayOf(to))) continue;
    out[d] = (out[d] ?? 0) + m.macros.kcal;
  }
  return out;
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Comidas en memoria (pruebas).
class MockMealLogRepository implements MealLogRepository {
  final _added = <MealEntry>[];

  @override
  Future<List<MealEntry>> all() async => List.of(_added);

  @override
  Future<List<MealEntry>> mealsFor(DateTime day) async =>
      _added.where((m) => _sameDay(m.eatenAt, day)).toList();

  @override
  Future<void> add(MealEntry entry) async => _added.add(entry);

  @override
  Future<void> remove(String id) async => _added.removeWhere((m) => m.id == id);

  final _weights = <DateTime, double>{};

  @override
  Future<Map<DateTime, int>> dailyKcal(DateTime from, DateTime to) async => _kcalByDay(_added, from, to);

  @override
  Future<Map<DateTime, double>> weights() async => Map.of(_weights);

  @override
  Future<void> setWeight(DateTime day, double kg) async => _weights[_dayOf(day)] = kg;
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

  @override
  Future<List<MealEntry>> all() => _read();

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

  @override
  Future<Map<DateTime, int>> dailyKcal(DateTime from, DateTime to) async => _kcalByDay(await _read(), from, to);

  static const _weightsKey = 'alacena_weights_v1';

  @override
  Future<Map<DateTime, double>> weights() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_weightsKey);
      if (raw == null) return {};
      return {
        for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries)
          DateTime.parse(e.key): (e.value as num).toDouble(),
      };
    } catch (_) {
      return {}; // dato corrupto: se empieza de cero
    }
  }

  @override
  Future<void> setWeight(DateTime day, double kg) async {
    final all = await weights()..[_dayOf(day)] = kg;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_weightsKey, jsonEncode({
      for (final e in all.entries) e.key.toIso8601String().substring(0, 10): e.value,
    }));
  }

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
        if (m.detail != null) 'detail': m.detail,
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
        detail: j['detail'] as String?,
      );
}
