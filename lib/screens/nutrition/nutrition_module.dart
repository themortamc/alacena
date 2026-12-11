import 'package:material_ui/material_ui.dart';

import 'macro_calculator_screen.dart';
import 'nutrition_screen.dart';

export 'data/food_repository.dart';
export 'data/nutrition_profile_store.dart';
export 'domain/benefit_engine.dart';
export 'domain/calorie_calculator.dart';
export 'domain/food_item.dart';
export 'domain/nutrition_target.dart';
export 'domain/pantry_coach_engine.dart';
export 'domain/personalization_engine.dart';
export 'food_detail_screen.dart';
export 'macro_calculator_screen.dart';
export 'nutrition_screen.dart' show NutritionScreen;
export 'pantry_coach_screen.dart' show PantryCoachScreen;

/// Builder para conectar el módulo al `AppShell` sin tocar `main.dart`:
///
/// ```dart
/// AppShell(nutritionBuilder: nutritionScreenBuilder)
/// ```
Widget nutritionScreenBuilder(BuildContext context) => const NutritionScreen();

/// Acceso directo a la calculadora (por si otra pantalla la abre).
Widget macroCalculatorScreenBuilder(BuildContext context) =>
    const MacroCalculatorScreen();
