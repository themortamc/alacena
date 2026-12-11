import 'package:alacena/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IngredientName', () {
    test('ignora mayúsculas, tildes y plurales', () {
      expect(IngredientName.sameIngredient('Tomates', 'tomate'), isTrue);
      expect(IngredientName.sameIngredient('Limones', 'limón'), isTrue);
      expect(IngredientName.sameIngredient('Plátanos', 'platano'), isTrue);
      expect(IngredientName.sameIngredient('Huevos', 'Huevo'), isTrue);
    });

    test('resuelve sinónimos regionales', () {
      expect(IngredientName.sameIngredient('Aguacate', 'Palta'), isTrue);
      expect(IngredientName.sameIngredient('Patatas', 'Papa'), isTrue);
      expect(IngredientName.sameIngredient('Fideos', 'Tallarín'), isTrue);
    });

    test('no confunde ingredientes distintos', () {
      expect(IngredientName.sameIngredient('Cebolla', 'Cebolla china'), isFalse);
      expect(IngredientName.sameIngredient('Leche', 'Leche evaporada'), isFalse);
    });
  });
}
