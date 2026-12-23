import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/domain/repeat_meals.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('primero lo que más se come a esta hora, sin repetir nombres y con el último valor', () {
    MealEntry m(String name, MealType type, int day, int kcal) => MealEntry(
          id: '$name$day', name: name, type: type, emoji: '', eatenAt: DateTime(2026, 12, day),
          macros: Macros(kcal: kcal, protein: 1, carbs: 1, fat: 1),
        );
    final all = [
      m('Avena', MealType.breakfast, 1, 300),
      m('Milanesa', MealType.lunch, 1, 700),
      m('Milanesa', MealType.lunch, 2, 700),
      m('Milanesa', MealType.lunch, 3, 700),
      m('avena ', MealType.breakfast, 5, 350),
      m('Tostadas', MealType.breakfast, 6, 200),
    ];
    final r = repeatMeals(all, MealType.breakfast);
    expect(r.map((e) => e.name.trim().toLowerCase()), ['avena', 'tostadas', 'milanesa']);
    expect(r.first.macros.kcal, 350);
    expect(repeatMeals(all, MealType.breakfast, max: 1), hasLength(1));
    expect(repeatMeals([], MealType.lunch), isEmpty);
  });
}
