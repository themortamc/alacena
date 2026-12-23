import 'package:alacena/screens/nutrition/domain/calorie_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Calculadora Mifflin-St Jeor', () {
    test('calcula BMR y TDEE para un hombre de 30 años', () {
      final plan = CalorieCalculator.calculate(const CalculatorInput(
        sex: Sex.male,
        age: 30,
        heightCm: 180,
        weightKg: 80,
        activity: ActivityLevel.moderate,
        goal: FitnessGoal.maintain,
      ));

      // 10×80 + 6,25×180 − 5×30 + 5 = 1.780 kcal.
      expect(plan.bmr, 1780);
      expect(plan.tdee, 2759);
      expect(plan.kcal, closeTo(plan.targetKcal, 5));
      expect(plan.proteinG, 128);
      expect(plan.fatG, greaterThanOrEqualTo(48));
    });

    test('perder grasa baja las calorías y ganar músculo las sube', () {
      const base = CalculatorInput(
        sex: Sex.female,
        age: 28,
        heightCm: 165,
        weightKg: 62,
        activity: ActivityLevel.light,
        goal: FitnessGoal.maintain,
      );

      final maintain = CalorieCalculator.calculate(base);
      final lose = CalorieCalculator.calculate(base.copyWith(goal: FitnessGoal.lose));
      final gain = CalorieCalculator.calculate(base.copyWith(goal: FitnessGoal.gain));

      expect(lose.kcal, lessThan(maintain.kcal));
      expect(gain.kcal, greaterThan(maintain.kcal));
      expect(lose.targetKcal, lessThan(maintain.targetKcal));
      expect(gain.targetKcal, greaterThan(maintain.targetKcal));
    });

    test('los macros suman las calorías mostradas', () {
      for (final sex in Sex.values) {
        for (final goal in FitnessGoal.values) {
          final plan = CalorieCalculator.calculate(CalculatorInput(
            sex: sex,
            age: 40,
            heightCm: 172,
            weightKg: 95,
            activity: ActivityLevel.high,
            goal: goal,
          ));
          final sum = plan.proteinG * 4 + plan.carbsG * 4 + plan.fatG * 9;
          expect(sum, plan.kcal, reason: '${sex.name}/${goal.name}');
        }
      }
    });

    test('respeta el suelo de seguridad en déficit', () {
      final plan = CalorieCalculator.calculate(const CalculatorInput(
        sex: Sex.female,
        age: 20,
        heightCm: 140,
        weightKg: 40,
        activity: ActivityLevel.sedentary,
        goal: FitnessGoal.lose,
      ));
      expect(plan.kcal, greaterThanOrEqualTo(1200));
      expect(plan.proteinG, greaterThanOrEqualTo(40));
      expect(plan.carbsG, greaterThanOrEqualTo(50));
    });

    test('limita entradas fuera de rango', () {
      final plan = CalorieCalculator.calculate(const CalculatorInput(
        sex: Sex.male,
        age: 5,
        heightCm: 100,
        weightKg: 10,
        activity: ActivityLevel.sedentary,
        goal: FitnessGoal.maintain,
      ));
      expect(plan.bmr, greaterThan(0));
      expect(plan.kcal, greaterThanOrEqualTo(1500));
    });
  });
}
