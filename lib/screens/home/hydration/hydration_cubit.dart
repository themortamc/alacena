import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Agua tomada por día, en ml ("2026-12-19" → 1500). Se guardan los
/// últimos [keepDays] días.
class HydrationCubit extends Cubit<Map<String, int>> {
  HydrationCubit() : super(const {});

  static const glassMl = 250;
  static const keepDays = 35;
  static const _key = 'alacena_hydration_v1';

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Agua de [day] (0 si no hay registro).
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

  /// Suma (o resta, con valor negativo) agua en [day] (hoy por defecto). Nunca baja de 0.
  Future<void> add(int ml, {DateTime? day}) async {
    final key = _day(day ?? DateTime.now());
    final all = {...state, key: ((state[key] ?? 0) + ml).clamp(0, 10000)};
    final keys = all.keys.toList()..sort();
    for (final k in keys.take((keys.length - keepDays).clamp(0, keys.length))) {
      all.remove(k);
    }
    emit(all);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all));
  }
}
