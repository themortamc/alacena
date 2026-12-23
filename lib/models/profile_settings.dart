import 'nutrition.dart';

enum DietType {
  omnivore('Omnívora', ''),
  vegetarian('Vegetariana', 'Dieta vegetariana: sin carnes ni pescados.'),
  vegan('Vegana', 'Dieta vegana: sin productos de origen animal.'),
  pescatarian('Pescetariana', 'Dieta pescetariana: pescado y mariscos sí, otras carnes no.'),
  carnivore('Carnívora', 'Dieta carnívora: solo carnes, pescados, huevos y lácteos.'),
  keto('Keto', 'Dieta keto: muy pocos carbohidratos, sin granos ni frutas dulces.'),
  paleo('Paleo', 'Dieta paleo: sin granos ni lácteos.'),
  glutenFree('Sin gluten', 'Dieta sin gluten: sin trigo, cebada ni centeno.');

  const DietType(this.label, this.aiNote);
  final String label;

  /// Instrucción para la IA (vacía si no restringe nada).
  final String aiNote;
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
    this.hydrationGoalMl = 2000,
    this.hydrationReminders = false,
    this.hydrationIntervalHours = 2,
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

  /// Meta diaria de agua y recordatorios (cada N horas entre 8:00 y 22:00).
  final int hydrationGoalMl;
  final bool hydrationReminders;
  final int hydrationIntervalHours;

  DailyGoals get dailyGoals => DailyGoals(target: goals);

  ProfileSettings copyWith({
    Macros? goals,
    int? householdSize,
    DietType? diet,
    List<String>? excludedIngredients,
    int? expiryWarningDays,
    bool? demoData,
    int? hydrationGoalMl,
    bool? hydrationReminders,
    int? hydrationIntervalHours,
  }) =>
      ProfileSettings(
        goals: goals ?? this.goals,
        householdSize: householdSize ?? this.householdSize,
        diet: diet ?? this.diet,
        excludedIngredients: excludedIngredients ?? this.excludedIngredients,
        expiryWarningDays: expiryWarningDays ?? this.expiryWarningDays,
        demoData: demoData ?? this.demoData,
        hydrationGoalMl: hydrationGoalMl ?? this.hydrationGoalMl,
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
        'householdSize': householdSize,
        'diet': diet.name,
        'excludedIngredients': excludedIngredients,
        'expiryWarningDays': expiryWarningDays,
        'demoData': demoData,
        'hydrationGoalMl': hydrationGoalMl,
        'hydrationReminders': hydrationReminders,
        'hydrationIntervalHours': hydrationIntervalHours,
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
      hydrationGoalMl: (json['hydrationGoalMl'] as num?)?.toInt() ?? d.hydrationGoalMl,
      hydrationReminders: json['hydrationReminders'] as bool? ?? d.hydrationReminders,
      hydrationIntervalHours:
          (json['hydrationIntervalHours'] as num?)?.toInt() ?? d.hydrationIntervalHours,
    );
  }

  /// Valores por defecto de metas (para "Restablecer").
  static Macros get defaultGoals => const ProfileSettings().goals;
}
