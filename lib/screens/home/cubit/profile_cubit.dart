import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/profile_repository.dart';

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

  /// Ajusta una meta en pasos (+1 / -1). Los valores tienen piso razonable.
  Future<void> stepGoal(MacroKind kind, int steps) => _update((s) {
        final g = s.goals;
        int clamp(int v, int min, int max) => v.clamp(min, max);
        final next = switch (kind) {
          MacroKind.kcal => Macros(kcal: clamp(g.kcal + steps * kcalStep, 800, 6000), protein: g.protein, carbs: g.carbs, fat: g.fat),
          MacroKind.protein => Macros(kcal: g.kcal, protein: clamp(g.protein + steps * macroStep, 10, 400), carbs: g.carbs, fat: g.fat),
          MacroKind.carbs => Macros(kcal: g.kcal, protein: g.protein, carbs: clamp(g.carbs + steps * macroStep, 10, 800), fat: g.fat),
          MacroKind.fat => Macros(kcal: g.kcal, protein: g.protein, carbs: g.carbs, fat: clamp(g.fat + steps * macroStep, 10, 300)),
        };
        return s.copyWith(goals: next);
      });

  /// Reemplaza las metas (por ejemplo, con el resultado de la calculadora).
  Future<void> setGoals(Macros goals) => _update((s) => s.copyWith(goals: goals));

  /// Cambia solo las kcal: la proteína y la grasa se mantienen (en definición
  /// la proteína no se toca) y los carbohidratos absorben la diferencia.
  Future<void> setKcalGoal(int kcal) => _update((s) {
        final g = s.goals;
        final carbs = ((kcal - g.protein * 4 - g.fat * 9) / 4).round().clamp(50, 800);
        return s.copyWith(goals: Macros(kcal: kcal, protein: g.protein, carbs: carbs, fat: g.fat));
      });

  Future<void> resetGoals() => _update((s) => s.copyWith(goals: ProfileSettings.defaultGoals));

  Future<void> setHydrationReminders(bool enabled) =>
      _update((s) => s.copyWith(hydrationReminders: enabled));

  Future<void> setHydrationInterval(int hours) =>
      _update((s) => s.copyWith(hydrationIntervalHours: hours.clamp(1, 4)));

}

enum MacroKind { kcal, protein, carbs, fat }
