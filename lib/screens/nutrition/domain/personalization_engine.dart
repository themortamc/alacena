import '../data/food_repository.dart' show normalizeFoodText;

/// Un enfoque nutricional detectado en el texto libre del usuario.
class PersonalizationFocus {
  const PersonalizationFocus({
    required this.id,
    required this.label,
    required this.emoji,
    required this.nutrients,
    required this.summary,
  });

  final String id;
  final String label;
  final String emoji;

  /// Claves que entiende `FoodItem.nutrientByKey`.
  final List<String> nutrients;
  final String summary;
}

/// Resultado de interpretar la personalización del usuario.
class PersonalizationAnalysis {
  const PersonalizationAnalysis({
    required this.notes,
    required this.focuses,
    required this.summary,
  });

  final String notes;
  final List<PersonalizationFocus> focuses;

  /// Frase corta para mostrar en la pantalla. Nunca promete curas.
  final String summary;

  bool get hasNotes => notes.trim().isNotEmpty;
  bool get hasFocus => focuses.isNotEmpty;

  List<String> get nutrientKeys {
    final keys = <String>{};
    for (final focus in focuses) {
      keys.addAll(focus.nutrients);
    }
    return keys.toList();
  }

  String get focusLabel => focuses.map((f) => '${f.emoji} ${f.label}').join(' · ');
}

/// Traduce frases como "tengo el pelo seco" o "quiero cuidar mi piel" a
/// nutrientes concretos. No diagnostica ni reemplaza a un profesional.
abstract final class PersonalizationEngine {
  static const _rules = <_Rule>[
    _Rule(
      id: 'hair',
      words: ['pelo', 'cabello', 'calvicie', 'alopecia', 'cabello seco', 'pelo seco'],
      focus: PersonalizationFocus(
        id: 'hair',
        label: 'Cabello',
        emoji: '💇',
        nutrients: [
          'protein',
          'iron',
          'zinc',
          'vitaminA',
          'vitaminC',
          'vitaminE',
          'omega3',
          'folate',
        ],
        summary: 'Proteína, hierro, zinc y vitaminas A/C/E para nutrir el '
            'folículo y mantener la fibra fuerte.',
      ),
    ),
    _Rule(
      id: 'skin',
      words: ['piel', 'acne', 'acné', 'cutis', 'rostro', 'piel seca'],
      focus: PersonalizationFocus(
        id: 'skin',
        label: 'Piel',
        emoji: '✨',
        nutrients: ['vitaminA', 'vitaminC', 'vitaminE', 'zinc', 'omega3'],
        summary: 'Vitaminas A/C/E, zinc y omega-3 para el mantenimiento normal '
            'de la piel.',
      ),
    ),
    _Rule(
      id: 'digestion',
      words: [
        'digestion',
        'digestión',
        'estreñimiento',
        'estrenimiento',
        'intestino',
        'fibra',
        'transito',
        'tránsito',
      ],
      focus: PersonalizationFocus(
        id: 'digestion',
        label: 'Digestión',
        emoji: '🌱',
        nutrients: ['fiber', 'potassium', 'magnesium'],
        summary: 'Fibra, potasio y magnesio para acompañar el tránsito '
            'intestinal y la saciedad.',
      ),
    ),
    _Rule(
      id: 'energy',
      words: ['energia', 'energía', 'cansancio', 'fatiga', 'sin fuerza', 'entrenamiento'],
      focus: PersonalizationFocus(
        id: 'energy',
        label: 'Energía',
        emoji: '⚡',
        nutrients: ['iron', 'vitaminB12', 'magnesium', 'carbs'],
        summary: 'Hierro, B12, magnesio y carbohidratos para energía y '
            'rendimiento diario.',
      ),
    ),
    _Rule(
      id: 'muscle',
      words: ['musculo', 'músculo', 'masa muscular', 'fuerza', 'gimnasio', 'entrenar'],
      focus: PersonalizationFocus(
        id: 'muscle',
        label: 'Músculo',
        emoji: '💪',
        nutrients: ['protein', 'potassium', 'magnesium', 'zinc'],
        summary: 'Proteína, potasio, magnesio y zinc para el mantenimiento '
            'muscular.',
      ),
    ),
    _Rule(
      id: 'bones',
      words: ['hueso', 'huesos', 'osteoporosis', 'calcio', 'articulaciones'],
      focus: PersonalizationFocus(
        id: 'bones',
        label: 'Huesos',
        emoji: '🦴',
        nutrients: ['calcium', 'vitaminD', 'vitaminK', 'magnesium', 'protein'],
        summary: 'Calcio, vitaminas D/K y magnesio para huesos y articulaciones.',
      ),
    ),
    _Rule(
      id: 'immunity',
      words: ['defensas', 'inmunidad', 'inmune', 'resfrio', 'resfrío', 'gripe'],
      focus: PersonalizationFocus(
        id: 'immunity',
        label: 'Defensas',
        emoji: '🛡️',
        nutrients: ['vitaminC', 'zinc', 'selenium', 'vitaminA', 'vitaminD'],
        summary: 'Vitamina C, zinc, selenio y vitaminas A/D para las defensas.',
      ),
    ),
    _Rule(
      id: 'heart',
      words: ['corazon', 'corazón', 'colesterol', 'trigliceridos', 'triglicéridos', 'presion', 'presión'],
      focus: PersonalizationFocus(
        id: 'heart',
        label: 'Corazón',
        emoji: '❤️',
        nutrients: ['omega3', 'potassium', 'magnesium', 'fiber'],
        summary: 'Omega-3, potasio, magnesio y fibra para cuidar el corazón.',
      ),
    ),
    _Rule(
      id: 'iron',
      words: ['anemia', 'hierro', 'ferritina', 'hemoglobina'],
      focus: PersonalizationFocus(
        id: 'iron',
        label: 'Hierro',
        emoji: '🩸',
        nutrients: ['iron', 'vitaminC', 'folate', 'vitaminB12'],
        summary: 'Hierro, vitamina C, folato y B12 para la formación normal de '
            'glóbulos rojos.',
      ),
    ),
    _Rule(
      id: 'pregnancy',
      words: ['embarazo', 'embarazada', 'lactancia', 'amamantando'],
      focus: PersonalizationFocus(
        id: 'pregnancy',
        label: 'Embarazo y lactancia',
        emoji: '🤰',
        nutrients: ['folate', 'iron', 'calcium', 'vitaminD', 'protein'],
        summary: 'Folato, hierro, calcio y vitamina D para etapas de mayor '
            'demanda. Consulta siempre a tu profesional de salud.',
      ),
    ),
    _Rule(
      id: 'satiety',
      words: ['saciedad', 'hambre', 'ansiedad', 'picoteo', 'bajar de peso', 'perder grasa'],
      focus: PersonalizationFocus(
        id: 'satiety',
        label: 'Saciedad',
        emoji: '🍽️',
        nutrients: ['protein', 'fiber', 'potassium'],
        summary: 'Proteína, fibra y volumen para llegar con menos hambre a la '
            'próxima comida.',
      ),
    ),
    _Rule(
      id: 'hydration',
      words: ['hidratacion', 'hidratación', 'agua', 'sed'],
      focus: PersonalizationFocus(
        id: 'hydration',
        label: 'Hidratación',
        emoji: '💧',
        nutrients: ['potassium', 'magnesium'],
        summary: 'Potasio y magnesio acompañan el equilibrio de líquidos; '
            'completa el día con agua.',
      ),
    ),
  ];

  static PersonalizationAnalysis analyze(String notes) {
    final cleanNotes = notes.trim();
    if (cleanNotes.isEmpty) {
      return const PersonalizationAnalysis(
        notes: '',
        focuses: [],
        summary: 'Sin personalización todavía. Puedes escribir, por ejemplo, '
            '"tengo el pelo seco" o "quiero cuidar mi piel".',
      );
    }

    final normalized = normalizeFoodText(cleanNotes);
    final focuses = <PersonalizationFocus>[];
    final seen = <String>{};
    for (final rule in _rules) {
      final matches = rule.words.any((word) {
        final normalizedWord = normalizeFoodText(word);
        return normalizedWord.isNotEmpty && normalized.contains(normalizedWord);
      });
      if (!matches) continue;
      if (!seen.add(rule.focus.id)) continue;
      focuses.add(rule.focus);
      if (focuses.length == 3) break;
    }

    if (focuses.isEmpty) {
      return PersonalizationAnalysis(
        notes: cleanNotes,
        focuses: const [],
        summary: 'Usaremos tu texto para priorizar alimentos densos en '
            'nutrientes y explicarte por qué encajan con lo que tienes.',
      );
    }

    return PersonalizationAnalysis(
      notes: cleanNotes,
      focuses: focuses,
      summary: focuses.map((f) => f.summary).join(' '),
    );
  }
}

class _Rule {
  const _Rule({required this.id, required this.words, required this.focus});

  final String id;
  final List<String> words;
  final PersonalizationFocus focus;
}
