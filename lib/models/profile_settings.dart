import 'nutrition.dart';

enum DietType {
  omnivore('Omnívora'),
  vegetarian('Vegetariana'),
  vegan('Vegana');

  const DietType(this.label);
  final String label;
}

/// Metas y preferencias del usuario (pantalla Perfil).
class ProfileSettings {
  const ProfileSettings({
    this.goals = const Macros(kcal: 2100, protein: 130, carbs: 230, fat: 70),
    this.householdSize = 2,
    this.diet = DietType.omnivore,
    this.excludedIngredients = const [],
    this.expiryWarningDays = 3,
    this.demoData = demoDataDefault,
  });

  /// Interruptor de compilación: `--dart-define=ALACENA_DEMO=false` hace que
  /// la app arranque sin datos de ejemplo.
  static const demoDataDefault = bool.fromEnvironment('ALACENA_DEMO', defaultValue: true);

  final Macros goals;

  /// Para cuántas personas se cocina (escala los ingredientes de los platos).
  final int householdSize;
  final DietType diet;

  /// Ingredientes que el usuario evita (alergias o gustos).
  final List<String> excludedIngredients;

  /// Con cuántos días de anticipación avisar que algo vence.
  final int expiryWarningDays;

  /// Despensa y comidas de ejemplo (para la demo).
  final bool demoData;

  DailyGoals get dailyGoals => DailyGoals(target: goals);

  ProfileSettings copyWith({
    Macros? goals,
    int? householdSize,
    DietType? diet,
    List<String>? excludedIngredients,
    int? expiryWarningDays,
    bool? demoData,
  }) =>
      ProfileSettings(
        goals: goals ?? this.goals,
        householdSize: householdSize ?? this.householdSize,
        diet: diet ?? this.diet,
        excludedIngredients: excludedIngredients ?? this.excludedIngredients,
        expiryWarningDays: expiryWarningDays ?? this.expiryWarningDays,
        demoData: demoData ?? this.demoData,
      );

  Map<String, dynamic> toJson() => {
        'goals': {
          'kcal': goals.kcal,
          'protein': goals.protein,
          'carbs': goals.carbs,
          'fat': goals.fat,
        },
        'householdSize': householdSize,
        'diet': diet.name,
        'excludedIngredients': excludedIngredients,
        'expiryWarningDays': expiryWarningDays,
        'demoData': demoData,
      };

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
      householdSize: (json['householdSize'] as num?)?.toInt() ?? d.householdSize,
      diet: DietType.values.firstWhere(
        (e) => e.name == json['diet'],
        orElse: () => d.diet,
      ),
      excludedIngredients:
          (json['excludedIngredients'] as List<dynamic>?)?.cast<String>() ?? const [],
      expiryWarningDays: (json['expiryWarningDays'] as num?)?.toInt() ?? d.expiryWarningDays,
      demoData: json['demoData'] as bool? ?? d.demoData,
    );
  }

  /// Valores por defecto de metas (para "Restablecer").
  static Macros get defaultGoals => const ProfileSettings().goals;
}
