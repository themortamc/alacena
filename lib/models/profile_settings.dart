import 'nutrition.dart';

/// Metas y preferencias del usuario (pantalla Perfil).
class ProfileSettings {
  const ProfileSettings({
    this.goals = const Macros(kcal: 2100, protein: 130, carbs: 230, fat: 70),
    this.hydrationReminders = false,
    this.hydrationIntervalHours = 2,
  });

  final Macros goals;

  /// Recordatorios de agua cada N horas entre 8:00 y 22:00. La meta de agua
  /// sale del peso (`HydrationCalculator.dailyGoalMl`).
  final bool hydrationReminders;
  final int hydrationIntervalHours;

  DailyGoals get dailyGoals => DailyGoals(target: goals);

  ProfileSettings copyWith({
    Macros? goals,
    bool? hydrationReminders,
    int? hydrationIntervalHours,
  }) =>
      ProfileSettings(
        goals: goals ?? this.goals,
        hydrationReminders: hydrationReminders ?? this.hydrationReminders,
        hydrationIntervalHours: hydrationIntervalHours ?? this.hydrationIntervalHours,
      );

  Map<String, dynamic> toJson() => {
        'goals': {
          'kcal': goals.kcal,
          'protein': goals.protein,
          'carbs': goals.carbs,
          'fat': goals.fat,
        },
        'hydrationReminders': hydrationReminders,
        'hydrationIntervalHours': hydrationIntervalHours,
      };

  /// Ignora las claves viejas (comensales, dieta, exclusiones, meta de agua fija).
  factory ProfileSettings.fromJson(Map<String, dynamic> json) {
    const d = ProfileSettings();
    final g = json['goals'] as Map<String, dynamic>?;
    return ProfileSettings(
      goals: g == null
          ? d.goals
          : Macros(
              kcal: (g['kcal'] as num?)?.toInt() ?? d.goals.kcal,
              protein: (g['protein'] as num?)?.toInt() ?? d.goals.protein,
              carbs: (g['carbs'] as num?)?.toInt() ?? d.goals.carbs,
              fat: (g['fat'] as num?)?.toInt() ?? d.goals.fat,
            ),
      hydrationReminders: json['hydrationReminders'] as bool? ?? d.hydrationReminders,
      hydrationIntervalHours:
          (json['hydrationIntervalHours'] as num?)?.toInt() ?? d.hydrationIntervalHours,
    );
  }

  /// Valores por defecto de metas (para "Restablecer").
  static Macros get defaultGoals => const ProfileSettings().goals;
}
