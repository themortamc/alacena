import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/shopping_list_repository.dart';

class ShoppingListState {
  const ShoppingListState({this.items = const [], this.loaded = false});

  final List<ShoppingListItem> items;
  final bool loaded;

  List<ShoppingListItem> get pending => items.where((i) => !i.bought).toList();
  List<ShoppingListItem> get bought => items.where((i) => i.bought).toList();
  int get pendingCount => pending.length;

  Map<PantryCategory, List<ShoppingListItem>> get groupedPending {
    final map = <PantryCategory, List<ShoppingListItem>>{};
    for (final c in PantryCategory.values) {
      final list = pending.where((i) => i.category == c).toList();
      if (list.isNotEmpty) map[c] = list;
    }
    return map;
  }
}

/// Lista de compras: faltantes de platos, marcar comprados y pasarlos
/// a la despensa.
class ShoppingListCubit extends Cubit<ShoppingListState> {
  ShoppingListCubit({required this._repository})
      : super(const ShoppingListState());

  final ShoppingListRepository _repository;

  Future<void> load() async {
    try {
      final items = await _repository.load();
      emit(ShoppingListState(items: items, loaded: true));
    } catch (_) {
      emit(const ShoppingListState(loaded: true));
    }
  }

  /// Agrega lo que falta para un plato. Si ya estaba en la lista (pendiente),
  /// suma la cantidad. Devuelve cuántos ítems se agregaron o actualizaron.
  Future<int> addMissing(DishAvailability availability) async {
    final next = List<ShoppingListItem>.of(state.items);
    var count = 0;
    for (final ia in availability.toBuy) {
      final req = ia.requirement;
      final qty = ia.missingQuantity ?? req.quantity;
      final index = next.indexWhere((i) =>
          !i.bought &&
          IngredientName.sameIngredient(i.name, req.name) &&
          i.unit.isCompatibleWith(req.unit));
      if (index != -1) {
        final current = next[index];
        next[index] = current.copyWith(
          quantity: current.quantity + req.unit.convert(qty, current.unit),
        );
      } else {
        next.add(ShoppingListItem(
          id: IdGenerator.next('shop'),
          name: req.name,
          quantity: qty,
          unit: req.unit,
          category: Mocks.findInCatalog(req.name)?.category ?? PantryCategory.other,
          forDish: availability.dish.name,
        ));
      }
      count++;
    }
    await _persist(next);
    return count;
  }

  Future<void> toggle(String id) => _persist([
        for (final i in state.items) i.id == id ? i.copyWith(bought: !i.bought) : i,
      ]);

  Future<void> remove(String id) =>
      _persist(state.items.where((i) => i.id != id).toList());

  /// Quita los comprados de la lista y los devuelve como insumos para
  /// agregarlos a la despensa.
  Future<List<PantryItem>> takeBought() async {
    final bought = state.bought;
    if (bought.isEmpty) return const [];
    final now = DateTime.now();
    await _persist(state.pending);
    return [
      for (final b in bought)
        PantryItem(
          id: IdGenerator.next('pan'),
          name: b.name,
          quantity: b.quantity,
          unit: b.unit,
          category: b.category,
          source: PantrySource.shoppingList,
          addedAt: now,
          expiresAt: switch (Mocks.findInCatalog(b.name)?.shelfLifeDays) {
            final int days => now.add(Duration(days: days)),
            null => null,
          },
        ),
    ];
  }

  Future<void> _persist(List<ShoppingListItem> next) async {
    emit(ShoppingListState(items: next, loaded: true));
    try {
      await _repository.save(next);
    } catch (_) {
      // Se mantiene en memoria; se reintentará en el próximo cambio.
    }
  }
}
