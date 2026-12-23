import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Un número por día ("2026-12-19" → 1500) guardado en el dispositivo: agua
/// tomada, minutos caminados. Conserva los últimos [keepDays] días.
abstract class DailyCounterCubit extends Cubit<Map<String, int>> {
  DailyCounterCubit({required this._key, required this._max}) : super(const {});

  static const keepDays = 35;

  final String _key;
  final int _max;

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Valor de [day] (0 si no hay registro).
  int on(DateTime day) => state[_day(day)] ?? 0;

  Future<Map<String, int>> _read(SharedPreferences prefs) async {
    try {
      final raw = prefs.getString(_key);
      if (raw == null) return {};
      return (jsonDecode(raw) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {}; // dato corrupto: se empieza de cero
    }
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    emit(await _read(prefs));
  }

  /// Suma (o resta, con valor negativo) en [day] (hoy por defecto). Nunca baja de 0.
  Future<void> add(int amount, {DateTime? day}) async {
    final key = _day(day ?? DateTime.now());
    final all = {...state, key: ((state[key] ?? 0) + amount).clamp(0, _max)};
    final keys = all.keys.toList()..sort();
    for (final k in keys.take((keys.length - keepDays).clamp(0, keys.length))) {
      all.remove(k);
    }
    emit(all);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all));
  }
}
