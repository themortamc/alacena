import '../domain/food_item.dart';

/// Beneficio de un alimento, derivado de su composición real.
class FoodBenefit {
  const FoodBenefit({
    required this.id,
    required this.title,
    required this.emoji,
    required this.description,
    required this.strength,
  });

  final String id;
  final String title;
  final String emoji;
  final String description;

  /// 0–1: qué tanto aporta este alimento del nutriente que origina el beneficio.
  final double strength;
}

/// Resultado del análisis: beneficios priorizados y avisos.
class FoodBenefitReport {
  const FoodBenefitReport({
    required this.benefits,
    required this.cautions,
    required this.notes,
  });

  final List<FoodBenefit> benefits;
  final List<String> cautions;
  final List<String> notes;

  bool get isEmpty => benefits.isEmpty;
}

/// Genera descripciones de beneficios a partir de los nutrientes por 100 g.
///
/// No hay textos escritos a mano por alimento: cada frase se compone con la
/// cantidad real y el porcentaje de referencia diaria para adultos.
class BenefitEngine {
  const BenefitEngine();

  // Referencias diarias para adulto (UE/USDA aproximadas).
  static const _proteinRef = 50.0;
  static const _fiberRef = 25.0;
  static const _vitaminCRef = 80.0;
  static const _vitaminARef = 800.0;
  static const _calciumRef = 800.0;
  static const _ironRef = 14.0;
  static const _vitaminB12Ref = 2.4;
  static const _folateRef = 200.0;
  static const _magnesiumRef = 375.0;
  static const _potassiumRef = 2000.0;
  static const _omega3Ref = 1.6;
  static const _zincRef = 10.0;
  static const _seleniumRef = 55.0;
  static const _vitaminERef = 12.0;
  static const _vitaminKRef = 75.0;
  static const _cholineRef = 425.0;
  static const _vitaminDRef = 5.0;
  static const _carbsRef = 275.0;
  static const _fatRef = 70.0;

  FoodBenefitReport analyze(FoodItem food) {
    final benefits = <FoodBenefit>[];
    final ids = <String>{};

    void add({
      required String id,
      required String title,
      required String emoji,
      required double amount,
      required double reference,
      required double minPercent,
      required String description,
    }) {
      if (!ids.add(id)) return;
      final percent = amount / reference * 100;
      if (percent < minPercent) return;
      benefits.add(FoodBenefit(
        id: id,
        title: title,
        emoji: emoji,
        description: description,
        strength: (percent / 100).clamp(0.0, 1.0),
      ));
    }

    void addNutrient({
      required String id,
      required String title,
      required String emoji,
      required double? amount,
      required double reference,
      required double minPercent,
      required String unit,
      required String sentence,
    }) {
      final value = amount;
      if (value == null || value <= 0) return;
      final percent = value / reference * 100;
      add(
        id: id,
        title: title,
        emoji: emoji,
        amount: value,
        reference: reference,
        minPercent: minPercent,
        description: '${formatNutrientAmount(value)} $unit por 100 g '
            '(${percent.round()} % de la referencia diaria). $sentence',
      );
    }

    // Macronutrientes y fibra.
    addNutrient(
      id: 'protein',
      title: 'Músculo',
      emoji: '💪',
      amount: food.protein,
      reference: _proteinRef,
      minPercent: 12,
      unit: 'g de proteína',
      sentence: 'Aporta los aminoácidos que reparan y mantienen el músculo.',
    );
    addNutrient(
      id: 'fiber',
      title: 'Digestión',
      emoji: '🌱',
      amount: food.fiber,
      reference: _fiberRef,
      minPercent: 12,
      unit: 'g de fibra',
      sentence: 'Favorece el tránsito intestinal y prolonga la saciedad.',
    );
    addNutrient(
      id: 'carbs',
      title: 'Energía',
      emoji: '⚡',
      amount: food.carbs,
      reference: _carbsRef,
      minPercent: 22,
      unit: 'g de carbohidratos',
      sentence: 'Combustible de uso rápido para el día y el entrenamiento.',
    );
    addNutrient(
      id: 'fat',
      title: 'Energía duradera',
      emoji: '🔋',
      amount: food.fat,
      reference: _fatRef,
      minPercent: 22,
      unit: 'g de grasa',
      sentence: 'Reserva de energía y ayuda a absorber vitaminas liposolubles.',
    );

    // Vitaminas y minerales.
    addNutrient(
      id: 'vitaminC',
      title: 'Defensas',
      emoji: '🛡️',
      amount: food.vitaminC,
      reference: _vitaminCRef,
      minPercent: 15,
      unit: 'mg de vitamina C',
      sentence: 'Apoya el sistema inmune y mejora la absorción del hierro.',
    );
    addNutrient(
      id: 'vitaminA',
      title: 'Visión y piel',
      emoji: '👁️',
      amount: food.vitaminA,
      reference: _vitaminARef,
      minPercent: 15,
      unit: 'µg de vitamina A',
      sentence: 'Contribuye a la visión normal y al mantenimiento de la piel.',
    );
    addNutrient(
      id: 'calcium',
      title: 'Huesos',
      emoji: '🦴',
      amount: food.calcium,
      reference: _calciumRef,
      minPercent: 15,
      unit: 'mg de calcio',
      sentence: 'Mineral esencial para huesos y dientes fuertes.',
    );
    addNutrient(
      id: 'iron',
      title: 'Sangre',
      emoji: '🩸',
      amount: food.iron,
      reference: _ironRef,
      minPercent: 15,
      unit: 'mg de hierro',
      sentence: 'Necesario para transportar oxígeno a todo el cuerpo.',
    );
    addNutrient(
      id: 'vitaminB12',
      title: 'Nervios',
      emoji: '🧠',
      amount: food.vitaminB12,
      reference: _vitaminB12Ref,
      minPercent: 15,
      unit: 'µg de vitamina B12',
      sentence: 'Mantiene el sistema nervioso y los glóbulos rojos sanos.',
    );
    addNutrient(
      id: 'folate',
      title: 'Células',
      emoji: '🧬',
      amount: food.folate,
      reference: _folateRef,
      minPercent: 15,
      unit: 'µg de folato',
      sentence: 'Participa en la división celular y la formación de ADN.',
    );
    addNutrient(
      id: 'magnesium',
      title: 'Músculos y nervios',
      emoji: '⚙️',
      amount: food.magnesium,
      reference: _magnesiumRef,
      minPercent: 15,
      unit: 'mg de magnesio',
      sentence: 'Interviene en la contracción muscular y el impulso nervioso.',
    );
    addNutrient(
      id: 'potassium',
      title: 'Presión arterial',
      emoji: '❤️',
      amount: food.potassium,
      reference: _potassiumRef,
      minPercent: 15,
      unit: 'mg de potasio',
      sentence: 'Ayuda a regular la presión arterial y el equilibrio de líquidos.',
    );
    addNutrient(
      id: 'omega3',
      title: 'Corazón',
      emoji: '🐟',
      amount: food.omega3,
      reference: _omega3Ref,
      minPercent: 15,
      unit: 'g de omega-3',
      sentence: 'Grasas que contribuyen a cuidar el corazón y el cerebro.',
    );
    addNutrient(
      id: 'zinc',
      title: 'Inmunidad',
      emoji: '🛡️',
      amount: food.zinc,
      reference: _zincRef,
      minPercent: 15,
      unit: 'mg de zinc',
      sentence: 'Mineral clave para las defensas y la cicatrización.',
    );
    addNutrient(
      id: 'selenium',
      title: 'Tiroides',
      emoji: '🦋',
      amount: food.selenium,
      reference: _seleniumRef,
      minPercent: 15,
      unit: 'µg de selenio',
      sentence: 'Colabora en el funcionamiento normal de la tiroides.',
    );
    addNutrient(
      id: 'vitaminE',
      title: 'Antioxidante',
      emoji: '🫧',
      amount: food.vitaminE,
      reference: _vitaminERef,
      minPercent: 15,
      unit: 'mg de vitamina E',
      sentence: 'Protege las células del daño oxidativo.',
    );
    addNutrient(
      id: 'vitaminK',
      title: 'Coagulación',
      emoji: '🧩',
      amount: food.vitaminK,
      reference: _vitaminKRef,
      minPercent: 15,
      unit: 'µg de vitamina K',
      sentence: 'Participa en la coagulación y en la salud ósea.',
    );
    addNutrient(
      id: 'choline',
      title: 'Memoria',
      emoji: '💡',
      amount: food.choline,
      reference: _cholineRef,
      minPercent: 12,
      unit: 'mg de colina',
      sentence: 'Relacionada con la memoria y el metabolismo del hígado.',
    );
    addNutrient(
      id: 'vitaminD',
      title: 'Huesos y defensas',
      emoji: '☀️',
      amount: food.vitaminD,
      reference: _vitaminDRef,
      minPercent: 15,
      unit: 'µg de vitamina D',
      sentence: 'Ayuda a absorber el calcio y apoya el sistema inmune.',
    );

    // Línea base: ningún alimento se queda sin descripción.
    if (!ids.contains('energy')) {
      if (food.kcal <= 0) {
        benefits.add(const FoodBenefit(
          id: 'hydration',
          title: 'Hidratación',
          emoji: '💧',
          description: 'Sin calorías: ayuda a completar la hidratación del día.',
          strength: 0.3,
        ));
        ids.add('hydration');
      } else {
        benefits.add(FoodBenefit(
          id: 'energy',
          title: 'Energía',
          emoji: '⚡',
          description: 'Aporta ${food.kcal.round()} kcal por 100 g. '
              'La energía que necesitas para moverte y entrenar.',
          strength: 0.18,
        ));
        ids.add('energy');
      }
    }

    if (food.kcal > 0 && food.kcal <= 100 && !ids.contains('light')) {
      benefits.add(FoodBenefit(
        id: 'light',
        title: 'Ligero',
        emoji: '🪶',
        description: 'Solo ${food.kcal.round()} kcal por 100 g: mucho volumen '
            'con poca energía, útil para controlar el apetito.',
        strength: 0.22,
      ));
    }

    if (!ids.contains('satiety') && (food.protein >= 5 || (food.fiber ?? 0) >= 1.5)) {
      benefits.add(FoodBenefit(
        id: 'satiety',
        title: 'Saciedad',
        emoji: '🍽️',
        description: 'Su proteína y fibra ayudan a que te sientas lleno por más tiempo.',
        strength: 0.16,
      ));
    }

    benefits.sort((a, b) => b.strength.compareTo(a.strength));
    final top = benefits.take(6).toList();

    // Avisos para moderar la porción.
    final cautions = <String>[];
    final sodium = food.sodium;
    if (sodium != null && sodium >= 600) {
      final pct = (sodium / 2000 * 100).round();
      cautions.add('Sodio alto: ${formatNutrientAmount(sodium)} mg por 100 g '
          '($pct % del límite diario de 2.000 mg).');
    }
    final sugar = food.sugar;
    if (sugar != null && sugar >= 15) {
      cautions.add('Azúcar alto: ${formatNutrientAmount(sugar)} g por 100 g. '
          'Revisa la porción si controlas tu glucosa.');
    }
    final trans = food.transFat;
    if (trans != null && trans >= 0.1) {
      cautions.add('Grasa trans: ${formatNutrientAmount(trans)} g por 100 g. '
          'Mejor reservarlo para ocasiones puntuales.');
    }
    if (food.kcal >= 500) {
      cautions.add('Muy calórico: ${food.kcal.round()} kcal por 100 g. '
          'Pesa la porción en lugar de servir a ojo.');
    }

    final notes = <String>[];
    if (food.isSpice) {
      notes.add('Las especias se usan en porciones pequeñas (1–5 g), '
          'así que los valores por 100 g no equivalen a una ración.');
    }
    if (food.isDrink) {
      notes.add('Los valores son por 100 ml; revisa el vaso o la botella para '
          'calcular tu porción real.');
    }

    return FoodBenefitReport(benefits: top, cautions: cautions, notes: notes);
  }
}
