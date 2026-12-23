import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/domain/diet_rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  bool ok(String name, DietType d) => DietRules.allowsIngredient(name, d);

  test('carnívora: solo carnes, huevos y lácteos', () {
    expect(ok('Pollo', DietType.carnivore), isTrue);
    expect(ok('Huevo', DietType.carnivore), isTrue);
    expect(ok('Espinaca', DietType.carnivore), isFalse);
    expect(ok('Arroz', DietType.carnivore), isFalse);
  });

  test('keto: sin granos ni frutas, sí verduras y carne', () {
    expect(ok('Arroz', DietType.keto), isFalse);
    expect(ok('Manzana', DietType.keto), isFalse);
    expect(ok('Espinaca', DietType.keto), isTrue);
    expect(ok('Pollo', DietType.keto), isTrue);
  });

  test('paleo: sin granos ni lácteos, pero con huevo', () {
    expect(ok('Queso', DietType.paleo), isFalse);
    expect(ok('Huevo', DietType.paleo), isTrue);
    expect(ok('Arroz', DietType.paleo), isFalse);
  });

  test('sin gluten acepta arroz; pescetariana no acepta pollo', () {
    expect(ok('Arroz', DietType.glutenFree), isTrue);
    expect(ok('Pollo', DietType.pescatarian), isFalse);
    expect(ok('Queso', DietType.pescatarian), isTrue);
  });

  test('vegana excluye huevo y lácteos; omnívora todo', () {
    expect(ok('Huevo', DietType.vegan), isFalse);
    expect(ok('Pollo', DietType.omnivore), isTrue);
    expect(ok('Ingrediente raro', DietType.keto), isTrue);
  });
}
