import 'dart:math' as math;

import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart';
import 'package:alacena/screens/tips/pet/widgets/accessory_painters.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_anchors.dart';
import 'package:material_ui/material_ui.dart';

/// Duración del saltito de celebración.
const double kPetCelebrationSeconds = 1.2;

/// Dorado base de los destellos (se mezcla con AppColors en PetView).
const Color kPetSparkleGold = Color(0xFFFFC83D);

const Color _kBodyVivid = Color(0xFF4ADE80);
const Color _kBodyDull = Color(0xFFA3A38A);
const Color _kLeafGreen = Color(0xFF22A45D);
const Color _kLeafBrown = Color(0xFF8A6A3B);
const Color _kInk = Color(0xFF2A2F2A);
const Color _kCheek = Color(0xFFF9A8D4);
const Color _kCloud = Color(0xFF9CA3AF);
const Color _kMouthRed = Color(0xFFB3263F);
const Color _kTongue = Color(0xFFF472B6);
const Color _kPetal = Color(0xFFF9A8D4);
const Color _kFlowerCore = Color(0xFFFDE047);

/// Velocidad relativa del vaivén según el ánimo (0 = sin movimiento).
double petMotionSpeed(PetMood mood) {
  if (mood == PetMood.marchito) {
    return 0;
  }
  if (mood == PetMood.decaido) {
    return 0.55;
  }
  if (mood == PetMood.feliz) {
    return 1.15;
  }
  if (mood == PetMood.radiante) {
    return 1.3;
  }
  return 1;
}

double _motionScale(PetMood mood) {
  if (mood == PetMood.marchito) {
    return 0;
  }
  if (mood == PetMood.decaido) {
    return 0.6;
  }
  return 1;
}

Color _alpha(Color c, double o) =>
    c.withAlpha((o.clamp(0.0, 1.0) * 255).round());

double _lerpD(double a, double b, double t) => a + (b - a) * t;

bool _sameEquipped(Map<AccessorySlot, String> a, Map<AccessorySlot, String> b) {
  if (identical(a, b)) {
    return true;
  }
  if (a.length != b.length) {
    return false;
  }
  for (final e in a.entries) {
    if (b[e.key] != e.value) {
      return false;
    }
  }
  return true;
}

/// Estado de movimiento mutable que PetView actualiza en cada tick de su
/// único AnimationController. El painter lo escucha (repaint) y así no hay
/// que reconstruir widgets por fotograma.
class PetMotion extends ChangeNotifier {
  /// Segundos reales acumulados.
  double time = 0;

  /// Segundos "de movimiento": avanza según la velocidad del ánimo.
  double phase = 0;

  /// Parpadeo 0 (abierto) a 1 (cerrado).
  double blink = 0;

  /// Progreso de la celebración 0..1, o -1 si no hay.
  double celebration = -1;

  double _celebrationStart = 0;

  static const List<double> _blinkStarts = [1.6, 4.2, 4.55];

  void startCelebration() {
    _celebrationStart = time;
    celebration = 0;
  }

  void advance(double dt, {required double speed, required bool canBlink}) {
    time += dt;
    phase += dt * speed;
    blink = canBlink ? _blinkAt(time) : 0;
    if (celebration >= 0) {
      final p = (time - _celebrationStart) / kPetCelebrationSeconds;
      celebration = p >= 1 ? -1 : p;
    }
    notifyListeners();
  }

  /// Vuelve al reposo sin notificar (lo llama PetView al apagar la animación).
  void reset() {
    time = 0;
    phase = 0;
    blink = 0;
    celebration = -1;
    _celebrationStart = 0;
  }

  static double _blinkAt(double t) {
    final m = t % 7.0;
    var b = 0.0;
    for (final s in _blinkStarts) {
      final d = (m - s) / 0.16;
      if (d >= 0 && d <= 1) {
        b = math.max(b, 1 - (2 * d - 1).abs()).toDouble();
      }
    }
    return b;
  }
}

class PetPainter extends CustomPainter {
  PetPainter({
    required this.vitality,
    required this.equipped,
    required this.motion,
    required this.shadowColor,
    required this.sparkleColor,
    required this.brightness,
  }) : super(repaint: motion);

  /// 0..100 (ya acotada por PetView).
  final int vitality;
  final Map<AccessorySlot, String> equipped;
  final PetMotion motion;

  /// Colores de lo que no es la mascota (vienen de AppColors).
  final Color shadowColor;
  final Color sparkleColor;
  final Brightness brightness;

  static const List<Offset> _idleSparkles = [
    Offset(-1.35, -0.6),
    Offset(1.45, -0.75),
    Offset(1.15, 0.35),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final a = PetAnchors.forSize(size);
    final r = a.radius;
    final t = vitality / 100.0;
    final mood = moodFor(vitality);

    final bg = equipped[AccessorySlot.background];
    if (bg != null) {
      paintBackground(canvas, size, bg);
    }

    final amp = _motionScale(mood);
    final phase = motion.phase;
    final sway = math.sin(phase * 2 * math.pi / 3.2) * 0.05 * amp;
    final breathe = math.sin(phase * 2 * math.pi / 2.4) * 0.012 * amp;
    final flutter = math.sin(phase * 2 * math.pi / 3.2 - 0.8) * 4.0 * amp;

    var hop = 0.0;
    var squash = 0.0;
    final p = motion.celebration;
    if (p >= 0) {
      hop = _hop(p);
      squash = _squash(p);
    }

    _paintShadow(canvas, a, hop);

    canvas.save();
    canvas.translate(a.center.dx, a.groundY - hop * r * 0.32);
    canvas.rotate(sway);
    canvas.scale(1 + squash * 0.6 - breathe * 0.5, 1 + breathe - squash);
    canvas.translate(-a.center.dx, -a.groundY);

    _paintLeaves(canvas, a, t, flutter, flower: mood == PetMood.radiante);
    _paintBody(canvas, a, Color.lerp(_kBodyDull, _kBodyVivid, t)!);
    _paintFace(canvas, a, mood);
    if (mood == PetMood.marchito) {
      _paintCloud(canvas, a);
    }
    for (final slot in const [
      AccessorySlot.neck,
      AccessorySlot.face,
      AccessorySlot.head,
    ]) {
      final id = equipped[slot];
      if (id != null) {
        paintWearable(canvas, id, a);
      }
    }
    canvas.restore();

    _paintSparkles(canvas, a, mood);
  }

  static double _hop(double p) {
    if (p < 0.1) {
      return 0;
    }
    if (p < 0.55) {
      return math.sin((p - 0.1) / 0.45 * math.pi);
    }
    if (p < 0.8) {
      return 0.3 * math.sin((p - 0.55) / 0.25 * math.pi);
    }
    return 0;
  }

  static double _squash(double p) {
    if (p < 0.1) {
      return 0.07 * math.sin(p / 0.1 * math.pi);
    }
    if (p >= 0.55 && p < 0.65) {
      return 0.08 * math.sin((p - 0.55) / 0.1 * math.pi);
    }
    return 0;
  }

  void _paintShadow(Canvas c, PetAnchors a, double hop) {
    final r = a.radius;
    final k = 1 - 0.3 * hop;
    final rect = Rect.fromCenter(
      center: Offset(a.center.dx, a.groundY + r * 0.05),
      width: r * 1.7 * k,
      height: r * 0.32 * k,
    );
    final paint = Paint()
      ..color = _alpha(shadowColor, 0.9)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06);
    c.drawOval(rect, paint);
  }

  void _paintBody(Canvas c, PetAnchors a, Color body) {
    final r = a.radius;
    final rect = Rect.fromCircle(center: a.center, radius: r);
    final shader = RadialGradient(
      center: const Alignment(-0.35, -0.45),
      radius: 1.0,
      colors: [
        Color.lerp(body, Colors.white, 0.28)!,
        body,
        Color.lerp(body, Colors.black, 0.14)!,
      ],
      stops: const [0.0, 0.55, 1.0],
    ).createShader(rect);
    c.drawCircle(a.center, r, Paint()..shader = shader);
    c.drawCircle(
      a.center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.03
        ..color = _alpha(Color.lerp(body, Colors.black, 0.35)!, 0.5),
    );
  }

  void _paintLeaves(
    Canvas c,
    PetAnchors a,
    double t,
    double flutterDeg, {
    required bool flower,
  }) {
    final r = a.radius;
    final leafColor = Color.lerp(_kLeafBrown, _kLeafGreen, t)!;
    final dark = Color.lerp(leafColor, Colors.black, 0.28)!;
    // Grados desde la horizontal hacia afuera (pantalla: negativo = arriba).
    final angle = _lerpD(70, -25, t);
    final length = r * _lerpD(0.86, 1.05, t);
    final width = r * 0.36;
    final tipDy = r * _lerpD(0.20, -0.14, t);

    final fill = Paint()..color = leafColor;
    final vein = Paint()
      ..color = _alpha(dark, 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.03
      ..strokeCap = StrokeCap.round;
    final leaf = Path()
      ..moveTo(0, 0)
      ..quadraticBezierTo(
        length * 0.45,
        -width + tipDy * 0.4,
        length,
        tipDy,
      )
      ..quadraticBezierTo(length * 0.5, width * 0.7 + tipDy * 0.4, 0, 0)
      ..close();
    final veinPath = Path()
      ..moveTo(length * 0.1, 0)
      ..quadraticBezierTo(
        length * 0.5,
        tipDy * 0.3,
        length * 0.88,
        tipDy * 0.92,
      );

    for (final side in const [-1.0, 1.0]) {
      c.save();
      c.translate(a.center.dx + side * r * 0.2, a.center.dy - r * 0.93);
      c.scale(side, 1);
      c.rotate((angle + flutterDeg * (side < 0 ? -0.6 : 1.0)) * math.pi / 180);
      c.drawPath(leaf, fill);
      c.drawPath(veinPath, vein);
      if (flower && side > 0) {
        _paintFlower(c, Offset(length * 0.97, tipDy), r * 0.13);
      }
      c.restore();
    }
  }

  void _paintFlower(Canvas c, Offset o, double rad) {
    final petal = Paint()..color = _kPetal;
    for (var i = 0; i < 5; i++) {
      final ang = i * 2 * math.pi / 5;
      c.drawCircle(
        o + Offset(math.cos(ang), math.sin(ang)) * rad,
        rad * 0.8,
        petal,
      );
    }
    c.drawCircle(o, rad * 0.6, Paint()..color = _kFlowerCore);
  }

  void _paintFace(Canvas c, PetAnchors a, PetMood mood) {
    final r = a.radius;
    final ink = Paint()..color = _kInk;
    final line = Paint()
      ..color = _kInk
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.055
      ..strokeCap = StrokeCap.round;

    _paintEye(c, r, a.leftEye, -1, mood, ink, line);
    _paintEye(c, r, a.rightEye, 1, mood, ink, line);

    if (mood == PetMood.feliz || mood == PetMood.radiante) {
      final cheek = Paint()
        ..color = _alpha(_kCheek, mood == PetMood.radiante ? 0.75 : 0.55);
      final cr = r * (mood == PetMood.radiante ? 0.11 : 0.10);
      c.drawCircle(a.leftEye.translate(-r * 0.12, r * 0.22), cr, cheek);
      c.drawCircle(a.rightEye.translate(r * 0.12, r * 0.22), cr, cheek);
    }

    _paintMouth(c, r, a.mouth, mood, line);
  }

  void _paintEye(
    Canvas c,
    double r,
    Offset e,
    double side,
    PetMood mood,
    Paint ink,
    Paint line,
  ) {
    if (mood == PetMood.marchito) {
      // Ojos cansados: media luna inferior con párpado pesado.
      final center = e.translate(0, r * 0.015);
      c.drawArc(
        Rect.fromCenter(center: center, width: r * 0.17, height: r * 0.17),
        0,
        math.pi,
        true,
        ink,
      );
      c.drawLine(
        center.translate(-r * 0.1, 0),
        center.translate(r * 0.1, 0),
        line,
      );
      return;
    }
    if (mood == PetMood.radiante) {
      // Ojos ^^
      final p = Path()
        ..moveTo(e.dx - r * 0.095, e.dy + r * 0.035)
        ..quadraticBezierTo(
          e.dx,
          e.dy - r * 0.13,
          e.dx + r * 0.095,
          e.dy + r * 0.035,
        );
      c.drawPath(p, line);
      return;
    }

    final open = 1 - motion.blink * 0.92;
    final h = r * (mood == PetMood.feliz ? 0.2 : 0.18) * open;
    c.drawOval(
      Rect.fromCenter(center: e, width: r * 0.15, height: h),
      ink,
    );
    if (open > 0.5) {
      c.drawCircle(
        e.translate(-r * 0.03, -r * 0.04),
        r * 0.028,
        Paint()..color = Colors.white,
      );
    }
    if (mood == PetMood.decaido) {
      // Cejas tristes: el extremo interior más alto.
      final outer = e.translate(side * r * 0.12, -r * 0.13);
      final inner = e.translate(-side * r * 0.10, -r * 0.24);
      c.drawLine(outer, inner, line);
    }
  }

  void _paintMouth(Canvas c, double r, Offset m, PetMood mood, Paint line) {
    if (mood == PetMood.marchito) {
      c.drawLine(m.translate(-r * 0.13, 0), m.translate(r * 0.13, 0), line);
      return;
    }
    if (mood == PetMood.decaido) {
      final p = Path()
        ..moveTo(m.dx - r * 0.15, m.dy + r * 0.04)
        ..quadraticBezierTo(m.dx, m.dy - r * 0.1, m.dx + r * 0.15, m.dy + r * 0.04);
      c.drawPath(p, line);
      return;
    }
    if (mood == PetMood.feliz) {
      final p = Path()
        ..moveTo(m.dx - r * 0.16, m.dy - r * 0.02)
        ..quadraticBezierTo(m.dx, m.dy + r * 0.17, m.dx + r * 0.16, m.dy - r * 0.02);
      c.drawPath(p, line);
      return;
    }
    if (mood == PetMood.radiante) {
      final left = Offset(m.dx - r * 0.19, m.dy - r * 0.03);
      final right = Offset(m.dx + r * 0.19, m.dy - r * 0.03);
      final mouth = Path()
        ..moveTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..cubicTo(
          right.dx - r * 0.02,
          m.dy + r * 0.25,
          left.dx + r * 0.02,
          m.dy + r * 0.25,
          left.dx,
          left.dy,
        )
        ..close();
      c.drawPath(mouth, Paint()..color = _kMouthRed);
      c.save();
      c.clipPath(mouth);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(m.dx, m.dy + r * 0.16),
          width: r * 0.24,
          height: r * 0.14,
        ),
        Paint()..color = _kTongue,
      );
      c.restore();
      return;
    }
    // Normal: línea corta casi recta.
    final p = Path()
      ..moveTo(m.dx - r * 0.09, m.dy)
      ..quadraticBezierTo(m.dx, m.dy + r * 0.03, m.dx + r * 0.09, m.dy);
    c.drawPath(p, line);
  }

  void _paintCloud(Canvas c, PetAnchors a) {
    final r = a.radius;
    final o = Offset(a.center.dx - r * 0.75, a.center.dy - r * 1.5);
    final paint = Paint()..color = _alpha(_kCloud, 0.92);
    c.drawCircle(o.translate(-r * 0.2, 0), r * 0.15, paint);
    c.drawCircle(o.translate(r * 0.02, -r * 0.1), r * 0.21, paint);
    c.drawCircle(o.translate(r * 0.26, 0), r * 0.15, paint);
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: o.translate(r * 0.03, r * 0.06),
          width: r * 0.64,
          height: r * 0.16,
        ),
        Radius.circular(r * 0.08),
      ),
      paint,
    );
  }

  void _paintSparkles(Canvas c, PetAnchors a, PetMood mood) {
    final r = a.radius;
    final paint = Paint();

    if (mood == PetMood.radiante) {
      for (var i = 0; i < _idleSparkles.length; i++) {
        final o = a.center + _idleSparkles[i] * r;
        final tw = 0.5 + 0.5 * math.sin(motion.time * 2 * math.pi / 1.8 + i * 2.1);
        paint.color = _alpha(sparkleColor, 0.35 + 0.65 * tw);
        _star(c, o, r * (0.10 + 0.07 * tw), paint);
      }
    }

    final p = motion.celebration;
    if (p >= 0) {
      final fade = math.sin(math.pi * p);
      for (var i = 0; i < 8; i++) {
        final ang = i * math.pi / 4 + 0.3;
        final dist = r * (1.2 + 0.65 * p + (i.isEven ? 0.0 : 0.12));
        final o = Offset(
          a.center.dx + math.cos(ang) * dist,
          a.center.dy - r * 0.1 + math.sin(ang) * dist * 0.85,
        );
        paint.color = _alpha(sparkleColor, fade);
        _star(c, o, r * (0.10 + 0.10 * fade), paint);
      }
    }
  }

  void _star(Canvas c, Offset o, double s, Paint paint) {
    final path = Path()
      ..moveTo(o.dx, o.dy - s)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + s, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy + s)
      ..quadraticBezierTo(o.dx, o.dy, o.dx - s, o.dy)
      ..quadraticBezierTo(o.dx, o.dy, o.dx, o.dy - s)
      ..close();
    c.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(PetPainter old) =>
      old.vitality != vitality ||
      old.brightness != brightness ||
      old.shadowColor != shadowColor ||
      old.sparkleColor != sparkleColor ||
      !identical(old.motion, motion) ||
      !_sameEquipped(old.equipped, equipped);
}
