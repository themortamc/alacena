import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/profile_repository.dart';
import '../domain/calorie_calculator.dart';

class ProfileState {
  const ProfileState({this.settings = const ProfileSettings(), this.loaded = false});

  final ProfileSettings settings;
  final bool loaded;
}

/// Metas diarias y preferencias del usuario.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit({required this._repository}) : super(const ProfileState());

  final ProfileRepository _repository;

  static const kcalStep = 50;
  static const macroStep = 5;

  Future<void> load() async {
    final settings = await _repository.load();
    emit(ProfileState(settings: settings, loaded: true));
  }

  Future<void> _update(ProfileSettings Function(ProfileSettings) change) async {
    final next = change(state.settings);
    emit(ProfileState(settings: next, loaded: true));
    try {
      await _repository.save(next);
    } catch (_) {
      // Se mantiene en memoria; se guardará en el próximo cambio.
    }
  }

  /// Ajusta una meta en pasos (+1 / -1). Las calorías y los gramos siempre
  /// cierran: tocar un macro recalcula las calorías; tocar las calorías mueve
  /// los carbohidratos.
  Future<void> stepGoal(MacroKind kind, int steps) {
    final g = state.settings.goals;
    final d = steps * macroStep;
    final (p, c, f) = (g.protein, g.carbs, g.fat);
    return switch (kind) {
      MacroKind.kcal => setKcalGoal(g.kcal + steps * kcalStep),
      MacroKind.protein => _setGrams((p + d).clamp(10, 400), c, f),
      MacroKind.carbs => _setGrams(p, (c + d).clamp(10, 800), f),
      MacroKind.fat => _setGrams(p, c, (f + d).clamp(10, 300)),
    };
  }

  Future<void> _setGrams(int protein, int carbs, int fat) => _update(
        (s) => s.copyWith(goals: Macros(kcal: 0, protein: protein, carbs: carbs, fat: fat).balanced),
      );

  /// Cambia solo las kcal: la proteína y la grasa se mantienen (en definición
  /// la proteína no se toca) y los carbohidratos absorben la diferencia. No
  /// baja de lo que suman la proteína, la grasa y el mínimo de carbohidratos.
  Future<void> setKcalGoal(int kcal) => _update((s) {
        final g = s.goals;
        final least = Macros(kcal: 0, protein: g.protein, carbs: Macros.minCarbs, fat: g.fat).balanced.kcal;
        final next = kcal > 6000 ? 6000 : (kcal < least ? least : kcal);
        return s.copyWith(
          goals: Macros(kcal: next, protein: g.protein, carbs: Macros.carbsFor(next, g.protein, g.fat), fat: g.fat),
        );
      });

  /// Guarda los datos del cuerpo y calcula las metas con ellos.
  Future<void> setBody(BodyProfile body, double kg) => _update(
        (s) => s.copyWith(body: body, setupDone: true, goals: CalorieCalculator.cutGoals(body, kg)),
      );

  Future<void> skipSetup() => _update((s) => s.copyWith(setupDone: true));

  Future<void> setHydrationReminders(bool enabled) =>
      _update((s) => s.copyWith(hydrationReminders: enabled));

  Future<void> setHydrationInterval(int hours) =>
      _update((s) => s.copyWith(hydrationIntervalHours: hours.clamp(1, 4)));

}

enum MacroKind { kcal, protein, carbs, fat }
