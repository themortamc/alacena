import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../../../services/service_models.dart' show DetectedIngredient;
import '../data/pantry_repository.dart';
import '../domain/dish_matcher.dart';

enum PantryStatus { initial, loading, ready, failure }

class PantryState {
  const PantryState({
    this.status = PantryStatus.initial,
    this.items = const [],
    this.selectedCategory,
    this.query = '',
    this.message,
  });

  final PantryStatus status;
  final List<PantryItem> items;

  /// Filtro de categoría (null = todas).
  final PantryCategory? selectedCategory;
  final String query;

  /// Aviso para el usuario (ej. error al guardar). Se limpia al siguiente cambio.
  final String? message;

  bool get isEmpty => status == PantryStatus.ready && items.isEmpty;

  /// Categorías que tienen al menos un insumo (para los chips de filtro).
  List<PantryCategory> get presentCategories => PantryCategory.values
      .where((c) => items.any((i) => i.category == c))
      .toList();

  /// Insumos filtrados y ordenados: primero lo que vence antes.
  List<PantryItem> get visibleItems {
    final q = IngredientName.normalize(query);
    final filtered = items.where((i) {
      final byCategory = selectedCategory == null || i.category == selectedCategory;
      final byQuery = q.isEmpty || i.normalizedName.contains(q);
      return byCategory && byQuery;
    }).toList();
    filtered.sort(_byExpirationThenName);
    return filtered;
  }

  /// Insumos visibles agrupados por categoría (en orden de categoría).
  Map<PantryCategory, List<PantryItem>> get grouped {
    final map = <PantryCategory, List<PantryItem>>{};
    for (final c in PantryCategory.values) {
      final list = visibleItems.where((i) => i.category == c).toList();
      if (list.isNotEmpty) map[c] = list;
    }
    return map;
  }

  List<PantryItem> expiringSoon(DateTime today, {int withinDays = 3}) =>
      items.where((i) => i.expiresSoon(today, withinDays: withinDays)).toList()
        ..sort(_byExpirationThenName);

  List<PantryItem> expired(DateTime today) =>
      items.where((i) => i.isExpired(today)).toList();

  static int _byExpirationThenName(PantryItem a, PantryItem b) {
    final ea = a.expiresAt, eb = b.expiresAt;
    if (ea != null && eb != null) {
      final c = ea.compareTo(eb);
      if (c != 0) return c;
    } else if (ea != null) {
      return -1;
    } else if (eb != null) {
      return 1;
    }
    return a.normalizedName.compareTo(b.normalizedName);
  }

  PantryState copyWith({
    PantryStatus? status,
    List<PantryItem>? items,
    PantryCategory? selectedCategory,
    bool clearCategory = false,
    String? query,
    String? message,
  }) {
    return PantryState(
      status: status ?? this.status,
      items: items ?? this.items,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      query: query ?? this.query,
      message: message,
    );
  }
}

/// Inventario de la despensa: alta (catálogo, foto, ticket, lista de compras),
/// fusión de duplicados, cantidades, vencimientos y "cociné este plato".
class PantryCubit extends Cubit<PantryState> {
  PantryCubit({required this._repository, DateTime Function()? clock})
      :         _clock = clock ?? DateTime.now,
        super(const PantryState());

  final PantryRepository _repository;
  final DateTime Function() _clock;

  DateTime get today => _clock();

  Future<void> load() async {
    emit(state.copyWith(status: PantryStatus.loading));
    try {
      final items = await _repository.load();
      emit(state.copyWith(status: PantryStatus.ready, items: items));
    } catch (_) {
      emit(state.copyWith(
        status: PantryStatus.failure,
        message: 'No pudimos leer tu despensa.',
      ));
    }
  }

  // ---------------------------------------------------------------------------
  // Altas
  // ---------------------------------------------------------------------------

  Future<int> addFromCatalog(List<CatalogIngredient> picks) {
    final now = _clock();
    return addItems([
      for (final c in picks)
        PantryItem(
          id: IdGenerator.next('pan'),
          name: c.name,
          quantity: c.defaultQuantity,
          unit: c.defaultUnit,
          category: c.category,
          source: PantrySource.catalog,
          addedAt: now,
          expiresAt: c.shelfLifeDays == null
              ? null
              : now.add(Duration(days: c.shelfLifeDays!)),
        ),
    ]);
  }

  /// Integra lo detectado por la IA (foto de alacena o de ticket).
  /// Punto de entrada para el módulo `capture`.
  Future<int> importDetected(
    List<DetectedIngredient> detected, {
    PantrySource source = PantrySource.photo,
  }) {
    final now = _clock();
    return addItems([
      for (final d in detected)
        if (d.name.trim().isNotEmpty) _fromDetected(d, source, now),
    ]);
  }

  PantryItem _fromDetected(DetectedIngredient d, PantrySource source, DateTime now) {
    final catalog = Mocks.findInCatalog(d.name);
    final number = RegExp(r'(\d+(?:[.,]\d+)?)').firstMatch(d.quantity);
    final parsedQty = number == null
        ? null
        : double.tryParse(number.group(1)!.replaceAll(',', '.'));
    final unit = MeasureUnit.parse(d.quantity) ?? catalog?.defaultUnit ?? MeasureUnit.unit;
    final shelf = d.expiresInDays ?? catalog?.shelfLifeDays;
    return PantryItem(
      id: IdGenerator.next('pan'),
      name: IngredientName.display(d.name),
      quantity: parsedQty ?? catalog?.defaultQuantity ?? 1,
      unit: unit,
      category: catalog?.category ?? PantryCategory.other,
      source: source,
      addedAt: now,
      expiresAt: shelf == null ? null : now.add(Duration(days: shelf)),
    );
  }

  /// Agrega insumos fusionando duplicados (mismo ingrediente y unidad
  /// compatible → se suman cantidades y se conserva el vencimiento más
  /// próximo). Devuelve cuántos insumos nuevos/fusionados se procesaron.
  Future<int> addItems(List<PantryItem> incoming) async {
    if (incoming.isEmpty) return 0;
    final next = List<PantryItem>.of(state.items);
    for (final item in incoming) {
      final index = next.indexWhere((p) =>
          IngredientName.sameIngredient(p.name, item.name) &&
          p.unit.isCompatibleWith(item.unit));
      if (index == -1) {
        next.add(item);
        continue;
      }
      final current = next[index];
      final merged = current.quantity + item.unit.convert(item.quantity, current.unit);
      next[index] = current.copyWith(
        quantity: merged,
        expiresAt: _earliest(current.expiresAt, item.expiresAt),
      );
    }
    await _persist(next);
    return incoming.length;
  }

  // ---------------------------------------------------------------------------
  // Edición
  // ---------------------------------------------------------------------------

  /// Paso de +/- según la unidad (1 u, 50 g, 0.5 kg, 100 ml, 0.5 l).
  static double stepFor(MeasureUnit unit) => switch (unit) {
        MeasureUnit.gram => 50,
        MeasureUnit.milliliter => 100,
        MeasureUnit.kilogram || MeasureUnit.liter => 0.5,
        MeasureUnit.unit || MeasureUnit.pack => 1,
      };

  /// Cambia la cantidad en [steps] pasos. Si llega a 0, se elimina.
  /// Devuelve el insumo eliminado (para "deshacer") o null.
  Future<PantryItem?> changeQuantity(String id, int steps) async {
    final index = state.items.indexWhere((i) => i.id == id);
    if (index == -1) return null;
    final item = state.items[index];
    final value = item.quantity + stepFor(item.unit) * steps;
    if (value <= 0.0001) return remove(id);
    final next = List<PantryItem>.of(state.items)..[index] = item.copyWith(quantity: value);
    await _persist(next);
    return null;
  }

  Future<void> updateItem(PantryItem updated) async {
    final next = [
      for (final i in state.items) i.id == updated.id ? updated : i,
    ];
    await _persist(next);
  }

  Future<PantryItem?> remove(String id) async {
    final index = state.items.indexWhere((i) => i.id == id);
    if (index == -1) return null;
    final removed = state.items[index];
    final next = List<PantryItem>.of(state.items)..removeAt(index);
    await _persist(next);
    return removed;
  }

  Future<void> restore(PantryItem item) async {
    if (state.items.any((i) => i.id == item.id)) return;
    await _persist([...state.items, item]);
  }

  Future<int> removeExpired() async {
    final now = _clock();
    final next = state.items.where((i) => !i.isExpired(now)).toList();
    final removed = state.items.length - next.length;
    if (removed > 0) await _persist(next);
    return removed;
  }

  /// Descuenta de la despensa lo que usa un plato ("Cociné este plato").
  /// Se consume primero lo que vence antes (cero desperdicio).
  Future<void> cookDish(Dish dish) async {
    final now = _clock();
    var next = List<PantryItem>.of(state.items);
    for (final req in dish.requirements) {
      var pending = req.quantity;
      final candidates = next
          .where((p) =>
              IngredientName.sameIngredient(p.name, req.name) &&
              !p.isExpired(now) &&
              p.unit.isCompatibleWith(req.unit))
          .toList()
        ..sort(PantryState._byExpirationThenName);
      for (final c in candidates) {
        if (pending <= 0) break;
        final have = c.unit.convert(c.quantity, req.unit);
        final used = have < pending ? have : pending;
        pending -= used;
        final left = c.quantity - req.unit.convert(used, c.unit);
        next = left <= 0.0001
            ? (next..removeWhere((p) => p.id == c.id))
            : [for (final p in next) p.id == c.id ? p.copyWith(quantity: left) : p];
      }
    }
    await _persist(next);
  }

  // ---------------------------------------------------------------------------
  // Datos de demostración
  // ---------------------------------------------------------------------------

  static bool isDemoItem(PantryItem item) => item.id.startsWith('demo_');

  /// Primer arranque con demo activa: siembra la despensa de ejemplo una
  /// sola vez (si el usuario la borra, no vuelve a aparecer).
  Future<void> seedDemoIfNeeded() async {
    await _whenLoaded();
    if (await _repository.isDemoSeeded()) return;
    await addDemoData();
  }

  /// Agrega los insumos de ejemplo que falten (sin fusionarlos con los del
  /// usuario, para poder quitarlos después).
  Future<void> addDemoData() async {
    await _whenLoaded();
    final ids = state.items.map((i) => i.id).toSet();
    final demo = Mocks.demoPantry(_clock()).where((d) => !ids.contains(d.id));
    await _persist([...state.items, ...demo]);
    await _repository.setDemoSeeded(true);
  }

  /// Quita solo los insumos de ejemplo; lo que cargó el usuario se queda.
  Future<int> removeDemoData() async {
    await _whenLoaded();
    final next = state.items.where((i) => !isDemoItem(i)).toList();
    final removed = state.items.length - next.length;
    if (removed > 0) await _persist(next);
    return removed;
  }

  Future<void> _whenLoaded() async {
    if (state.status == PantryStatus.ready || state.status == PantryStatus.failure) return;
    if (state.status == PantryStatus.initial) await load();
    await stream.firstWhere(
      (s) => s.status == PantryStatus.ready || s.status == PantryStatus.failure,
    );
  }

  // ---------------------------------------------------------------------------
  // Filtros
  // ---------------------------------------------------------------------------

  void selectCategory(PantryCategory? category) {
    emit(category == null
        ? state.copyWith(clearCategory: true)
        : state.copyWith(selectedCategory: category));
  }

  void search(String query) => emit(state.copyWith(query: query));

  // ---------------------------------------------------------------------------
  // Derivados útiles para otras pantallas
  // ---------------------------------------------------------------------------

  /// Platos ordenados por qué tan listos están, escalados a [servings].
  List<DishAvailability> rankDishes(List<Dish> dishes, {int? servings}) =>
      DishMatcher.rank(
        servings == null ? dishes : [for (final d in dishes) d.scaledTo(servings)],
        state.items,
        today: _clock(),
      );

  bool contains(String ingredientName) =>
      state.items.any((i) => IngredientName.sameIngredient(i.name, ingredientName));

  // ---------------------------------------------------------------------------

  Future<void> _persist(List<PantryItem> next) async {
    // Se actualiza la UI primero (optimista) y luego se guarda.
    emit(state.copyWith(status: PantryStatus.ready, items: next));
    try {
      await _repository.save(next);
    } catch (_) {
      emit(state.copyWith(
        message: 'No se pudo guardar. Tus cambios siguen en pantalla; '
            'intenta de nuevo.',
      ));
    }
  }

  static DateTime? _earliest(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isBefore(b) ? a : b;
  }
}
