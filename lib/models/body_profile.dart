/// Datos del cuerpo para calcular las metas. El peso no va acá: sale de las
/// pesadas del Diario.
class BodyProfile {
  const BodyProfile({
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.movement,
    this.walking = Training.none,
    this.strength = Training.none,
    this.cardio = Training.none,
  });

  final Sex sex;
  final int age;
  final int heightCm;
  final DailyMovement movement;

  /// Caminatas: días por semana y minutos en total de cada uno de esos días.
  final Training walking;
  final Training strength;
  final Training cardio;

  Map<String, dynamic> toJson() => {
        'sex': sex.name,
        'age': age,
        'heightCm': heightCm,
        'movement': movement.name,
        'walking': walking.toJson(),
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
      walking: Training.fromJson(json['walking']),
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

/// Cómo es el día **sin contar caminatas ni entrenamiento**. [factor]
/// multiplica al metabolismo basal: sale del cálculo por horas de FAO/OMS 2001
/// sin su hora de caminata (sedentario 1,46; de pie 8 h, 1,57). Sentado es el
/// piso de lo medido con agua doblemente marcada (Black 1996: 1,4–1,5).
enum DailyMovement {
  seated('Casi todo sentado', 'Estudio, oficina o casa', 1.40),
  some('Algo de movimiento', 'Te levantas seguido, haces tareas de la casa', 1.45),
  onFeet('Mucho tiempo de pie', 'Atención al público, cocina, docencia', 1.55),
  physical('Trabajo físico', 'Cargar, construir o limpiar durante horas', 1.80);

  const DailyMovement(this.label, this.description, this.factor);

  final String label;
  final String description;
  final double factor;
}

/// Actividad que se repite cada semana: veces por semana y minutos de cada sesión.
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
