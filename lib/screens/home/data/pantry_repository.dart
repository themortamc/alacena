import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/models.dart';

/// Persistencia del inventario de la despensa.
abstract class PantryRepository {
  Future<List<PantryItem>> load();
  Future<void> save(List<PantryItem> items);

  /// Si ya se cargó la despensa de ejemplo alguna vez (para no volver a
  /// sembrarla si el usuario la borró).
  Future<bool> isDemoSeeded();
  Future<void> setDemoSeeded(bool value);
}

/// Guarda la despensa en el dispositivo (funciona sin internet).
class LocalPantryRepository implements PantryRepository {
  static const _itemsKey = 'alacena_pantry_v1';
  static const _seededKey = 'alacena_pantry_seeded_v1';

  @override
  Future<List<PantryItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_itemsKey);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => PantryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Datos corruptos de una versión anterior: se empieza limpio.
      return const [];
    }
  }

  @override
  Future<void> save(List<PantryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _itemsKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  @override
  Future<bool> isDemoSeeded() async =>
      (await SharedPreferences.getInstance()).getBool(_seededKey) ?? false;

  @override
  Future<void> setDemoSeeded(bool value) async =>
      (await SharedPreferences.getInstance()).setBool(_seededKey, value);
}

/// Implementación en memoria (tests).
class InMemoryPantryRepository implements PantryRepository {
  InMemoryPantryRepository([List<PantryItem> initial = const []])
      : _items = List.of(initial);

  List<PantryItem> _items;
  bool _seeded = false;
  bool failOnSave = false;

  @override
  Future<List<PantryItem>> load() async => List.of(_items);

  @override
  Future<void> save(List<PantryItem> items) async {
    if (failOnSave) throw Exception('save failed');
    _items = List.of(items);
  }

  @override
  Future<bool> isDemoSeeded() async => _seeded;

  @override
  Future<void> setDemoSeeded(bool value) async => _seeded = value;
}
