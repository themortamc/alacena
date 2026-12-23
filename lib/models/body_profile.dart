/// Datos del cuerpo para calcular las metas. El peso no va acá: sale de las
/// pesadas del Diario.
class BodyProfile {
  const BodyProfile({required this.sex, required this.age, required this.heightCm, required this.activity});

  final Sex sex;
  final int age;
  final int heightCm;
  final ActivityLevel activity;

  Map<String, dynamic> toJson() => {'sex': sex.name, 'age': age, 'heightCm': heightCm, 'activity': activity.name};

  /// `null` si falta o no se entiende algún dato: se vuelve a pedir.
  static BodyProfile? fromJson(Object? json) {
    if (json is! Map) return null;
    final sex = Sex.values.asNameMap()[json['sex']];
    final activity = ActivityLevel.values.asNameMap()[json['activity']];
    final age = json['age'], height = json['heightCm'];
    if (sex == null || activity == null || age is! num || height is! num) return null;
    return BodyProfile(sex: sex, age: age.toInt(), heightCm: height.toInt(), activity: activity);
  }
}

enum Sex {
  male('Hombre'),
  female('Mujer');

  const Sex(this.label);
  final String label;
}

enum ActivityLevel {
  sedentary('Sedentario', 'Trabajo de escritorio, poco movimiento', 1.2),
  light('Ligero', '1 o 2 entrenamientos por semana', 1.375),
  moderate('Moderado', '3 o 4 entrenamientos por semana', 1.55),
  high('Alto', '5 o 6 entrenamientos por semana', 1.725),
  athlete('Atleta', 'Entrenamiento diario o trabajo físico', 1.9);

  const ActivityLevel(this.label, this.description, this.factor);

  final String label;
  final String description;
  final double factor;
}
