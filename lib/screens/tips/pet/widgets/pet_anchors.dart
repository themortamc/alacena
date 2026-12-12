import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Puntos de referencia del dibujo de Brote, para que los accesorios (P4)
/// se dibujen sin conocer el código del cuerpo.
///
/// Todas las posiciones son las del cuerpo en reposo. El painter aplica
/// el vaivén y el salto con un único transform que también envuelve a los
/// accesorios, así que estos NO deben animarse por su cuenta.
///
/// [radius] es la unidad de medida de todo el dibujo: el bulbo es un
/// círculo de radio [radius] centrado en [center].
@immutable
class PetAnchors {
  const PetAnchors({
    required this.center,
    required this.headTop,
    required this.leftEye,
    required this.rightEye,
    required this.mouth,
    required this.neck,
    required this.radius,
    required this.groundY,
  });

  factory PetAnchors.forSize(Size size) {
    final s = math.min(size.width, size.height).toDouble();
    final r = s * 0.25;
    final center = Offset(size.width / 2, size.height / 2 + s * 0.10);
    return PetAnchors(
      center: center,
      headTop: Offset(center.dx, center.dy - r),
      leftEye: Offset(center.dx - r * 0.36, center.dy - r * 0.08),
      rightEye: Offset(center.dx + r * 0.36, center.dy - r * 0.08),
      mouth: Offset(center.dx, center.dy + r * 0.30),
      neck: Offset(center.dx, center.dy + r * 0.66),
      radius: r,
      groundY: center.dy + r,
    );
  }

  /// Centro del bulbo.
  final Offset center;

  /// Punto más alto del bulbo (las hojas salen un poco a los lados).
  final Offset headTop;
  final Offset leftEye;
  final Offset rightEye;
  final Offset mouth;

  /// Zona baja del bulbo donde iría un collar o bufanda.
  final Offset neck;

  /// Radio del bulbo; unidad de medida de todo el dibujo.
  final double radius;

  /// Coordenada Y del suelo (base del bulbo).
  final double groundY;

  @override
  bool operator ==(Object other) =>
      other is PetAnchors &&
      other.center == center &&
      other.headTop == headTop &&
      other.leftEye == leftEye &&
      other.rightEye == rightEye &&
      other.mouth == mouth &&
      other.neck == neck &&
      other.radius == radius &&
      other.groundY == groundY;

  @override
  int get hashCode => Object.hash(
        center,
        headTop,
        leftEye,
        rightEye,
        mouth,
        neck,
        radius,
        groundY,
      );
}
