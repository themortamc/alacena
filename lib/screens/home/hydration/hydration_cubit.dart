import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Agua tomada hoy, en ml. Se guarda por día (solo los últimos 7).
class HydrationCubit extends Cubit<int> {
  HydrationCubit() : super(0);

  static const glassMl = 250;
  static const _key = 'alacena_hydration_v1';

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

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
    emit((await _read(prefs))[_day(DateTime.now())] ?? 0);
  }

  /// Suma (o resta, con valor negativo) agua de hoy. Nunca baja de 0.
  Future<void> add(int ml) async {
    final next = (state + ml).clamp(0, 10000);
    emit(next);
    final prefs = await SharedPreferences.getInstance();
    final all = await _read(prefs);
    all[_day(DateTime.now())] = next;
    final keep = all.keys.toList()..sort();
    for (final k in keep.take((keep.length - 7).clamp(0, keep.length))) {
      all.remove(k);
    }
    await prefs.setString(_key, jsonEncode(all));
  }
}
