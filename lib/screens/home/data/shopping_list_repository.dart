import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../models/models.dart';

abstract class ShoppingListRepository {
  Future<List<ShoppingListItem>> load();
  Future<void> save(List<ShoppingListItem> items);
}

class LocalShoppingListRepository implements ShoppingListRepository {
  static const _key = 'alacena_shopping_list_v1';

  @override
  Future<List<ShoppingListItem>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List<dynamic>)
          .map((e) => ShoppingListItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> save(List<ShoppingListItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }
}

class InMemoryShoppingListRepository implements ShoppingListRepository {
  List<ShoppingListItem> _items = [];

  @override
  Future<List<ShoppingListItem>> load() async => List.of(_items);

  @override
  Future<void> save(List<ShoppingListItem> items) async => _items = List.of(items);
}
