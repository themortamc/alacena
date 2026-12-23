/// Datos del cuerpo para calcular las metas. El peso no va acá: sale de las
/// pesadas del Diario.
class BodyProfile {
  const BodyProfile({
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.movement,
    this.strength = Training.none,
    this.cardio = Training.none,
  });

  final Sex sex;
  final int age;
  final int heightCm;
  final DailyMovement movement;
  final Training strength;
  final Training cardio;

  Map<String, dynamic> toJson() => {
        'sex': sex.name,
        'age': age,
        'heightCm': heightCm,
        'movement': movement.name,
        'strength': strength.toJson(),
        'cardio': cardio.toJson(),
      };

  /// `null` si falta o no se entiende algún dato: se vuelve a pedir.
  static BodyProfile? fromJson(Object? json) {
    if (json is! Map) return null;
    final sex = Sex.values.asNameMap()[json['sex']];
    final movement = DailyMovement.values.asNameMap()[json['movement']];
    final age = json['age'], height = json['heightCm'];
    if (sex == null || movement == null || age is! num || height is! num) return null;
    return BodyProfile(
      sex: sex,
      age: age.toInt(),
      heightCm: height.toInt(),
      movement: movement,
      strength: Training.fromJson(json['strength']),
      cardio: Training.fromJson(json['cardio']),
    );
  }
}

enum Sex {
  male('Hombre'),
  female('Mujer');

  const Sex(this.label);
  final String label;
}

/// Cómo es el día **sin contar el entrenamiento**. [factor] multiplica al
/// metabolismo basal: valores medidos con agua doblemente marcada (Black 1996:
/// sentado 1,4–1,5) y el cálculo por horas de FAO/OMS 2001 (de pie 8 h: 1,64).
enum DailyMovement {
  seated('Casi todo sentado', 'Estudio, oficina o casa. Menos de 5.000 pasos', 1.40),
  some('Algo de movimiento', 'Caminas un rato cada día. 5.000 a 10.000 pasos', 1.50),
  onFeet('De pie o caminando', 'Buena parte del día. Más de 10.000 pasos', 1.65),
  physical('Trabajo físico', 'Cargar, construir o limpiar durante horas', 1.85);

  const DailyMovement(this.label, this.description, this.factor);

  final String label;
  final String description;
  final double factor;
}

/// Entrenamiento habitual: veces por semana y minutos de cada sesión.
class Training {
  const Training(this.perWeek, this.minutes);

  static const none = Training(0, 0);

  final int perWeek;
  final int minutes;

  double get hoursPerDay => perWeek * minutes / 60 / 7;

  Map<String, dynamic> toJson() => {'perWeek': perWeek, 'minutes': minutes};

  static Training fromJson(Object? json) {
    if (json is! Map) return none;
    final n = json['perWeek'], m = json['minutes'];
    return n is num && m is num ? Training(n.toInt(), m.toInt()) : none;
  }
}
