import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/models.dart';

/// Comidas registradas por día.
abstract class MealLogRepository {
  Future<List<MealEntry>> mealsFor(DateTime day, {required bool includeDemo});

  /// Registra una comida (por ejemplo, un plato escaneado).
  Future<void> add(MealEntry entry);

  /// Borra una comida registrada. Las de ejemplo no se pueden borrar.
  Future<void> remove(String id);
}

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Solo comidas de ejemplo (para pruebas); lo agregado vive en memoria.
class MockMealLogRepository implements MealLogRepository {
  MockMealLogRepository({this.clock = DateTime.now});

  final DateTime Function() clock;
  final _added = <MealEntry>[];

  @override
  Future<List<MealEntry>> mealsFor(DateTime day, {required bool includeDemo}) async {
    final added = _added.where((m) => _sameDay(m.eatenAt, day)).toList();
    if (!includeDemo) return added;
    final today = clock();
    final d = DateTime(day.year, day.month, day.day);
    final t = DateTime(today.year, today.month, today.day);
    if (d.isAfter(t)) return added;
    return [...Mocks.mealsFor(day), ...added];
  }

  @override
  Future<void> add(MealEntry entry) async => _added.add(entry);

  @override
  Future<void> remove(String id) async => _added.removeWhere((m) => m.id == id);
}

/// Comidas reales guardadas en el dispositivo, más las de ejemplo si la demo está activa.
class LocalMealLogRepository implements MealLogRepository {
  LocalMealLogRepository({DateTime Function() clock = DateTime.now})
      : _demo = MockMealLogRepository(clock: clock);

  static const _key = 'alacena_meals_v1';
  final MockMealLogRepository _demo;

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
  Future<List<MealEntry>> mealsFor(DateTime day, {required bool includeDemo}) async {
    final saved = (await _read()).where((m) => _sameDay(m.eatenAt, day)).toList();
    final demo = includeDemo ? await _demo.mealsFor(day, includeDemo: true) : <MealEntry>[];
    return [...demo, ...saved]..sort((a, b) => a.eatenAt.compareTo(b.eatenAt));
  }

  @override
  Future<void> add(MealEntry entry) async => _write(await _read()..add(entry));

  @override
  Future<void> remove(String id) async => _write(await _read()..removeWhere((m) => m.id == id));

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
