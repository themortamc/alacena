import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/dish_recipe_source.dart';
import '../domain/dish_matcher.dart';

sealed class DishSearchState {
  const DishSearchState();
}

class DishSearchIdle extends DishSearchState {
  const DishSearchIdle();
}

class DishSearchLoading extends DishSearchState {
  const DishSearchLoading(this.query);
  final String query;
}

class DishSearchFound extends DishSearchState {
  const DishSearchFound(this.query, this.availability, this.baseDish);
  final String query;

  /// Disponibilidad calculada sobre el plato ya escalado a las porciones.
  final DishAvailability availability;

  /// Plato tal como vino del catálogo/IA (sin escalar).
  final Dish baseDish;

  int get servings => availability.dish.servings;
}

class DishSearchNotFound extends DishSearchState {
  const DishSearchNotFound(this.query, this.suggestions);
  final String query;
  final List<Dish> suggestions;
}

class DishSearchFailure extends DishSearchState {
  const DishSearchFailure(this.query, this.message);
  final String query;
  final String message;
}

/// "¿Qué quiero cocinar?" → busca el plato y calcula Tengo / Poco / Me falta.
class DishSearchCubit extends Cubit<DishSearchState> {
  DishSearchCubit({required this._source, DateTime Function()? clock})
      :         _clock = clock ?? DateTime.now,
        super(const DishSearchIdle());

  final DishRecipeSource _source;
  final DateTime Function() _clock;
  int _requestId = 0;

  DishSearchFound _found(String query, Dish base, List<PantryItem> pantry, int? servings) {
    final dish = servings == null ? base : base.scaledTo(servings);
    return DishSearchFound(query, DishMatcher.evaluate(dish, pantry, today: _clock()), base);
  }

  /// Busca un plato por texto. [servings] escala los ingredientes
  /// (por defecto, las porciones del perfil).
  Future<void> search(String query, List<PantryItem> pantry, {int? servings}) async {
    final q = query.trim();
    if (q.isEmpty) {
      emit(const DishSearchIdle());
      return;
    }
    final id = ++_requestId;
    emit(DishSearchLoading(q));
    try {
      final lookup = await _source.find(q);
      if (id != _requestId || isClosed) return; // llegó una búsqueda más nueva
      switch (lookup) {
        case DishFound(:final dish):
          emit(_found(q, dish, pantry, servings));
        case DishNotFound(:final suggestions):
          emit(DishSearchNotFound(q, suggestions));
      }
    } catch (_) {
      if (id != _requestId || isClosed) return;
      emit(DishSearchFailure(q, 'No pudimos buscar ese plato. Intenta de nuevo.'));
    }
  }

  /// Muestra directamente un plato ya conocido (ej. desde "Puedes cocinar ya").
  void showDish(Dish dish, List<PantryItem> pantry, {int? servings}) {
    _requestId++;
    emit(_found(dish.name, dish, pantry, servings));
  }

  /// Selector rápido de porciones.
  void setServings(int servings, List<PantryItem> pantry) {
    final s = state;
    if (s is! DishSearchFound || servings < 1 || servings > 12) return;
    emit(_found(s.query, s.baseDish, pantry, servings));
  }

  /// Recalcula el resultado cuando cambia la despensa.
  void refresh(List<PantryItem> pantry) {
    final s = state;
    if (s is DishSearchFound) {
      emit(_found(s.query, s.baseDish, pantry, s.servings));
    }
  }
}
