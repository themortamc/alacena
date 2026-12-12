import 'dart:math' as math;

import 'package:alacena/screens/tips/pet/widgets/pet_anchors.dart';
import 'package:material_ui/material_ui.dart';

// El contrato ubica AccessoryThumb en este archivo; vive en accessory_thumb.dart
// y se reexporta aquí para que ambos imports funcionen.
export 'package:alacena/screens/tips/pet/widgets/accessory_thumb.dart';

const String kBgKitchen = 'bg_kitchen';
const String kBgGarden = 'bg_garden';

enum _Wearable { chefHat, leafCrown, sunglasses, roundGlasses, scarf, bow }

/// Resuelve únicamente los ids del catálogo. Cualquier id desconocido => null.
_Wearable? _wearableOf(String id) => switch (id) {
  'chef_hat' => _Wearable.chefHat,
  'leaf_crown' => _Wearable.leafCrown,
  'sunglasses' => _Wearable.sunglasses,
  'round_glasses' => _Wearable.roundGlasses,
  'scarf' => _Wearable.scarf,
  'bow_tie' => _Wearable.bow,
  _ => null,
};

/// true si [id] es un fondo que sabemos dibujar.
bool isBackgroundAccessory(String id) => id == kBgKitchen || id == kBgGarden;

// ---------------------------------------------------------------------------
// Colores fijos de los accesorios (no dependen del modo oscuro).
// ---------------------------------------------------------------------------
const Color _kHatFill = Color(0xFFF7F5EF);
const Color _kHatOutline = Color(0xFF8E959C);
const Color _kHatPleat = Color(0x55808890);

const Color _kLeafA = Color(0xFF7CB342);
const Color _kLeafB = Color(0xFF558B2F);
const Color _kLeafVein = Color(0x66FFFFFF);
const Color _kCrownStem = Color(0xFF6B8E23);
const Color _kBerry = Color(0xFFE5484D);

const Color _kSunLens = Color(0xEB222B36);
const Color _kSunFrame = Color(0xFF11151A);
const Color _kSunGlint = Color(0x66FFFFFF);

const Color _kRoundFrame = Color(0xFFC58B2B);
const Color _kRoundLens = Color(0x33BFE3FF);

const Color _kScarfMain = Color(0xFFD84343);
const Color _kScarfStripe = Color(0xFFF2A65A);
const Color _kScarfOutline = Color(0xFF8E2B2B);

const Color _kBowMain = Color(0xFFE5568F);
const Color _kBowOutline = Color(0xFFA82B5C);
const Color _kBowShine = Color(0x66FFFFFF);

Paint _fill(Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.fill
  ..isAntiAlias = true;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

// ---------------------------------------------------------------------------
// API pública
// ---------------------------------------------------------------------------

/// Dibuja un accesorio llevable (cabeza/cara/cuello) solo con [PetAnchors].
/// Un id desconocido no dibuja nada.
void paintWearable(Canvas c, String accessoryId, PetAnchors a) {
  switch (_wearableOf(accessoryId)) {
    case _Wearable.chefHat:
      _chefHat(c, a);
      break;
    case _Wearable.leafCrown:
      _leafCrown(c, a);
      break;
    case _Wearable.sunglasses:
      _sunglasses(c, a);
      break;
    case _Wearable.roundGlasses:
      _roundGlasses(c, a);
      break;
    case _Wearable.scarf:
      _scarf(c, a);
      break;
    case _Wearable.bow:
      _bow(c, a);
      break;
    case null:
      return;
  }
}

/// Región (en coordenadas de [a]) que encuadra el accesorio. La usa
/// [AccessoryThumb] para hacer zoom. Null si el id es desconocido.
Rect? accessoryFocusRect(String accessoryId, PetAnchors a) {
  final r = a.radius;
  Rect square(Offset center, double side) =>
      Rect.fromCenter(center: center, width: side, height: side);
  switch (_wearableOf(accessoryId)) {
    case _Wearable.chefHat:
      return square(Offset(a.headTop.dx, a.headTop.dy - r * 0.35), r * 1.9);
    case _Wearable.leafCrown:
      return square(Offset(a.headTop.dx, a.headTop.dy + r * 0.05), r * 2.0);
    case _Wearable.sunglasses:
    case _Wearable.roundGlasses:
      final mid = Offset.lerp(a.leftEye, a.rightEye, 0.5)!;
      final side = (a.rightEye.dx - a.leftEye.dx).abs() + r * 1.0;
      return square(mid, math.max(side, r * 1.2).toDouble());
    case _Wearable.scarf:
      return square(Offset(a.neck.dx + r * 0.1, a.neck.dy + r * 0.2), r * 1.9);
    case _Wearable.bow:
      return square(a.neck, r * 1.4);
    case null:
      return null;
  }
}

/// Fondos suaves y semitransparentes (legibles en claro y oscuro).
/// Un id desconocido no dibuja nada.
void paintBackground(Canvas c, Size size, String backgroundId) {
  if (size.isEmpty) return;
  switch (backgroundId) {
    case kBgKitchen:
      _kitchen(c, size);
      break;
    case kBgGarden:
      _garden(c, size);
      break;
    default:
      return;
  }
}

// ---------------------------------------------------------------------------
// Cabeza
// ---------------------------------------------------------------------------

void _chefHat(Canvas c, PetAnchors a) {
  final r = a.radius;
  final cx = a.headTop.dx;
  final yBase = a.headTop.dy + r * 0.10;
  final bandH = r * 0.30;
  final bandW = r * 1.10; // angosto: deja asomar las hojas por los lados
  final yBandTop = yBase - bandH;

  final outline = _stroke(_kHatOutline, r * 0.09);
  final fill = _fill(_kHatFill);

  final band = RRect.fromLTRBR(
    cx - bandW / 2, yBandTop, cx + bandW / 2, yBase, Radius.circular(r * 0.08),
  );
  final body = RRect.fromLTRBR(
    cx - bandW * 0.46,
    yBandTop - r * 0.30,
    cx + bandW * 0.46,
    yBandTop + r * 0.02,
    Radius.circular(r * 0.10),
  );
  final puffs = <(Offset, double)>[
    (Offset(cx - bandW * 0.30, yBandTop - r * 0.22), r * 0.27),
    (Offset(cx + bandW * 0.30, yBandTop - r * 0.22), r * 0.27),
    (Offset(cx, yBandTop - r * 0.40), r * 0.33),
  ];

  // Contorno primero, relleno después: queda solo el borde exterior.
  c.drawRRect(body, outline);
  for (final p in puffs) {
    c.drawCircle(p.$1, p.$2, outline);
  }
  c.drawRRect(band, outline);

  c.drawRRect(body, fill);
  for (final p in puffs) {
    c.drawCircle(p.$1, p.$2, fill);
  }
  c.drawRRect(band, fill);

  final pleat = _stroke(_kHatPleat, r * 0.03);
  for (var i = -1; i <= 1; i++) {
    final x = cx + i * bandW * 0.22;
    c.drawLine(
      Offset(x, yBandTop + bandH * 0.15),
      Offset(x, yBase - bandH * 0.15),
      pleat,
    );
  }
  c.drawLine(
    Offset(cx - bandW / 2 + r * 0.05, yBandTop),
    Offset(cx + bandW / 2 - r * 0.05, yBandTop),
    pleat,
  );
}

void _leaf(Canvas c, Offset p, double angle, double len, Paint fill, Paint vein) {
  c.save();
  c.translate(p.dx, p.dy);
  c.rotate(angle);
  final path = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(len * 0.45, -len * 0.40, len, 0)
    ..quadraticBezierTo(len * 0.45, len * 0.40, 0, 0)
    ..close();
  c.drawPath(path, fill);
  c.drawLine(Offset(len * 0.12, 0), Offset(len * 0.85, 0), vein);
  c.restore();
}

void _leafCrown(Canvas c, PetAnchors a) {
  final r = a.radius;
  final cx = a.headTop.dx;
  final center = Offset(cx, a.headTop.dy + r * 0.42);
  final rx = r * 0.80;
  final ry = r * 0.55;
  final len = r * 0.36;

  // Tallo en arco.
  c.drawArc(
    Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
    math.pi * 1.08,
    math.pi * 0.84,
    false,
    _stroke(_kCrownStem, r * 0.05),
  );

  final vein = _stroke(_kLeafVein, r * 0.02);
  final fills = [_fill(_kLeafA), _fill(_kLeafB)];
  const ts = [1.12, 1.24, 1.36, 1.46];

  for (var i = 0; i < ts.length; i++) {
    final t = ts[i] * math.pi;
    // Lado izquierdo: las hojas apuntan hacia la parte alta.
    final pl = Offset(center.dx + rx * math.cos(t), center.dy + ry * math.sin(t));
    final tangent = math.atan2(ry * math.cos(t), -rx * math.sin(t));
    _leaf(c, pl, tangent - 0.30, len, fills[i % 2], vein);

    // Lado derecho: simétrico.
    final tr = 3 * math.pi - t;
    final pr = Offset(center.dx + rx * math.cos(tr), center.dy + ry * math.sin(tr));
    final tangentR = math.atan2(-ry * math.cos(tr), rx * math.sin(tr));
    _leaf(c, pr, tangentR + 0.30, len, fills[(i + 1) % 2], vein);
  }
  // Hoja central.
  _leaf(
    c,
    Offset(cx, center.dy - ry * 0.96),
    -math.pi / 2,
    len * 1.05,
    fills[0],
    vein,
  );
  // Bayitas.
  final berry = _fill(_kBerry);
  c.drawCircle(Offset(cx - rx * 0.62, center.dy - ry * 0.80), r * 0.05, berry);
  c.drawCircle(Offset(cx + rx * 0.62, center.dy - ry * 0.80), r * 0.05, berry);
}

// ---------------------------------------------------------------------------
// Cara
// ---------------------------------------------------------------------------

double _eyeDistance(PetAnchors a) =>
    math.max((a.rightEye.dx - a.leftEye.dx).abs(), a.radius * 0.5).toDouble();

void _sunglasses(Canvas c, PetAnchors a) {
  final r = a.radius;
  final d = _eyeDistance(a);
  final hw = math.min(math.max(d * 0.34, r * 0.20), r * 0.40).toDouble();
  final hh = hw * 0.80;
  final frame = _stroke(_kSunFrame, r * 0.07);
  final lens = _fill(_kSunLens);
  final glint = _stroke(_kSunGlint, r * 0.03);

  RRect lensAt(Offset e) => RRect.fromRectAndCorners(
        Rect.fromCenter(center: e, width: hw * 2, height: hh * 2),
        topLeft: Radius.circular(hw * 0.20),
        topRight: Radius.circular(hw * 0.20),
        bottomLeft: Radius.circular(hw * 0.70),
        bottomRight: Radius.circular(hw * 0.70),
      );

  final left = lensAt(a.leftEye);
  final right = lensAt(a.rightEye);

  // Patillas y puente.
  c.drawLine(
    Offset(left.left, a.leftEye.dy - hh * 0.3),
    Offset(left.left - r * 0.30, a.leftEye.dy - hh * 0.6),
    frame,
  );
  c.drawLine(
    Offset(right.right, a.rightEye.dy - hh * 0.3),
    Offset(right.right + r * 0.30, a.rightEye.dy - hh * 0.6),
    frame,
  );
  c.drawLine(
    Offset(left.right, a.leftEye.dy - hh * 0.35),
    Offset(right.left, a.rightEye.dy - hh * 0.35),
    frame,
  );

  for (final l in [left, right]) {
    c.drawRRect(l, lens);
    c.drawRRect(l, frame);
    c.drawLine(
      Offset(l.left + hw * 0.45, l.top + hh * 0.55),
      Offset(l.left + hw * 0.95, l.top + hh * 0.25),
      glint,
    );
  }
}

void _roundGlasses(Canvas c, PetAnchors a) {
  final r = a.radius;
  final d = _eyeDistance(a);
  final lr = math.min(math.max(d * 0.30, r * 0.20), r * 0.38).toDouble();
  final frame = _stroke(_kRoundFrame, r * 0.06);
  final lens = _fill(_kRoundLens);

  // Puente curvo.
  final bridge = Path()
    ..moveTo(a.leftEye.dx + lr, a.leftEye.dy)
    ..quadraticBezierTo(
      (a.leftEye.dx + a.rightEye.dx) / 2,
      a.leftEye.dy - lr * 0.55,
      a.rightEye.dx - lr,
      a.rightEye.dy,
    );
  c.drawPath(bridge, frame);

  // Patillas.
  c.drawLine(
    Offset(a.leftEye.dx - lr, a.leftEye.dy),
    Offset(a.leftEye.dx - lr - r * 0.28, a.leftEye.dy - r * 0.10),
    frame,
  );
  c.drawLine(
    Offset(a.rightEye.dx + lr, a.rightEye.dy),
    Offset(a.rightEye.dx + lr + r * 0.28, a.rightEye.dy - r * 0.10),
    frame,
  );

  for (final e in [a.leftEye, a.rightEye]) {
    c.drawCircle(e, lr, lens);
    c.drawCircle(e, lr, frame);
  }
}

// ---------------------------------------------------------------------------
// Cuello
// ---------------------------------------------------------------------------

void _scarf(Canvas c, PetAnchors a) {
  final r = a.radius;
  final n = a.neck;
  final bandH = r * 0.30;
  final bandW = r * 1.45;
  final outline = _stroke(_kScarfOutline, r * 0.08);
  final main = _fill(_kScarfMain);
  final stripe = _fill(_kScarfStripe);

  void piece(RRect shape) {
    c.drawRRect(shape, outline);
    c.drawRRect(shape, main);
    c.save();
    c.clipRRect(shape);
    final step = r * 0.26;
    for (var x = shape.left - step; x < shape.right + step; x += step) {
      c.drawRect(Rect.fromLTWH(x, shape.top, step * 0.45, shape.height), stripe);
    }
    c.restore();
  }

  final band = RRect.fromRectAndRadius(
    Rect.fromCenter(center: n, width: bandW, height: bandH),
    Radius.circular(bandH / 2),
  );
  final tail = RRect.fromRectAndRadius(
    Rect.fromLTWH(n.dx + bandW * 0.12, n.dy + bandH * 0.15, r * 0.28, r * 0.66),
    Radius.circular(r * 0.07),
  );

  piece(band);
  piece(tail);

  final fringe = _stroke(_kScarfMain, r * 0.05);
  for (var i = 0; i < 3; i++) {
    final x = tail.left + tail.width * (0.2 + 0.3 * i);
    c.drawLine(Offset(x, tail.bottom), Offset(x, tail.bottom + r * 0.10), fringe);
  }
}

void _bow(Canvas c, PetAnchors a) {
  final r = a.radius;
  final cx = a.neck.dx;
  final cy = a.neck.dy;
  final w = r * 0.52;
  final h = r * 0.30;
  final outline = _stroke(_kBowOutline, r * 0.07);
  final fill = _fill(_kBowMain);

  Path wing(double dir) => Path()
    ..moveTo(cx, cy)
    ..cubicTo(cx + dir * w * 0.4, cy - h, cx + dir * w, cy - h * 0.9, cx + dir * w, cy)
    ..cubicTo(cx + dir * w, cy + h * 0.9, cx + dir * w * 0.4, cy + h, cx, cy)
    ..close();

  final left = wing(-1);
  final right = wing(1);
  c.drawPath(left, outline);
  c.drawPath(right, outline);
  c.drawPath(left, fill);
  c.drawPath(right, fill);

  final shine = _stroke(_kBowShine, r * 0.025);
  c.drawLine(Offset(cx - w * 0.75, cy - h * 0.35), Offset(cx - w * 0.35, cy - h * 0.45), shine);
  c.drawLine(Offset(cx + w * 0.35, cy - h * 0.45), Offset(cx + w * 0.75, cy - h * 0.35), shine);

  final knot = RRect.fromRectAndRadius(
    Rect.fromCenter(center: Offset(cx, cy), width: r * 0.20, height: r * 0.28),
    Radius.circular(r * 0.07),
  );
  c.drawRRect(knot, outline);
  c.drawRRect(knot, fill);
}

// ---------------------------------------------------------------------------
// Fondos
// ---------------------------------------------------------------------------

void _kitchen(Canvas c, Size s) {
  final w = s.width;
  final h = s.height;
  c.save();
  c.clipRect(Offset.zero & s);

  // Azulejos (pared hasta el mesón).
  final tile = s.shortestSide / 6;
  final gap = math.max(1.0, tile * 0.07).toDouble();
  final tileFill = _fill(const Color(0x266FA8BF));
  final wallBottom = h * 0.82;
  for (var y = 0.0; y < wallBottom; y += tile) {
    for (var x = 0.0; x < w; x += tile) {
      c.drawRRect(
        RRect.fromLTRBR(
          x + gap / 2,
          y + gap / 2,
          x + tile - gap / 2,
          math.min(y + tile, wallBottom).toDouble() - gap / 2,
          Radius.circular(tile * 0.12),
        ),
        tileFill,
      );
    }
  }

  // Repisa.
  final shelfY = h * 0.30;
  final shelfH = h * 0.035;
  final wood = _fill(const Color(0x998B5E3C));
  c.drawRect(Rect.fromLTRB(w * 0.06, shelfY, w * 0.94, shelfY + shelfH), wood);
  for (final x in [0.14, 0.86]) {
    final bracket = Path()
      ..moveTo(w * x - w * 0.025, shelfY + shelfH)
      ..lineTo(w * x + w * 0.025, shelfY + shelfH)
      ..lineTo(w * x, shelfY + shelfH + h * 0.05)
      ..close();
    c.drawPath(bracket, wood);
  }

  // Frascos sobre la repisa: (x, ancho, alto, color).
  final jars = <(double, double, double, Color)>[
    (0.13, 0.10, 0.15, const Color(0x809CCC65)),
    (0.27, 0.08, 0.11, const Color(0x80FFB74D)),
    (0.73, 0.08, 0.12, const Color(0x80EF9A9A)),
    (0.87, 0.10, 0.16, const Color(0x8081D4FA)),
  ];
  final lid = _fill(const Color(0x99795548));
  final shine = _stroke(const Color(0x66FFFFFF), math.max(1.0, w * 0.006).toDouble());
  for (final j in jars) {
    final jw = w * j.$2;
    final jh = h * j.$3;
    final left = w * j.$1 - jw / 2;
    final top = shelfY - jh;
    c.drawRRect(
      RRect.fromLTRBR(left, top, left + jw, shelfY, Radius.circular(jw * 0.18)),
      _fill(j.$4),
    );
    c.drawRect(Rect.fromLTRB(left + jw * 0.1, top - jh * 0.14, left + jw * 0.9, top), lid);
    c.drawLine(
      Offset(left + jw * 0.22, top + jh * 0.2),
      Offset(left + jw * 0.22, top + jh * 0.7),
      shine,
    );
  }

  // Mesón.
  c.drawRect(Rect.fromLTRB(0, wallBottom, w, h), _fill(const Color(0x338B5E3C)));
  c.drawLine(
    Offset(0, wallBottom),
    Offset(w, wallBottom),
    _stroke(const Color(0x668B5E3C), math.max(1.0, h * 0.008).toDouble()),
  );
  c.restore();
}

void _garden(Canvas c, Size s) {
  final w = s.width;
  final h = s.height;
  c.save();
  c.clipRect(Offset.zero & s);

  // Sol suave.
  final sun = Offset(w * 0.82, h * 0.16);
  c.drawCircle(sun, s.shortestSide * 0.16, _fill(const Color(0x1FFFC107)));
  c.drawCircle(sun, s.shortestSide * 0.09, _fill(const Color(0x40FFC107)));

  // Colinas.
  final back = Path()
    ..moveTo(0, h * 0.78)
    ..quadraticBezierTo(w * 0.25, h * 0.56, w * 0.55, h * 0.76)
    ..quadraticBezierTo(w * 0.80, h * 0.90, w, h * 0.70)
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  c.drawPath(back, _fill(const Color(0x4081C784)));

  final front = Path()
    ..moveTo(0, h * 0.88)
    ..quadraticBezierTo(w * 0.35, h * 0.68, w * 0.70, h * 0.86)
    ..quadraticBezierTo(w * 0.88, h * 0.93, w, h * 0.84)
    ..lineTo(w, h)
    ..lineTo(0, h)
    ..close();
  c.drawPath(front, _fill(const Color(0x554CAF50)));

  // Hojas sueltas: (x, y, tamaño, ángulo, tono).
  final leaves = <(double, double, double, double, Color)>[
    (0.10, 0.18, 0.12, -0.6, const Color(0x4D66BB6A)),
    (0.24, 0.40, 0.09, 0.5, const Color(0x4D43A047)),
    (0.06, 0.55, 0.10, -0.2, const Color(0x4D81C784)),
    (0.92, 0.42, 0.10, 2.6, const Color(0x4D66BB6A)),
    (0.76, 0.34, 0.08, 2.0, const Color(0x4D43A047)),
    (0.40, 0.10, 0.08, 0.9, const Color(0x4D81C784)),
  ];
  final vein = _stroke(const Color(0x40FFFFFF), math.max(1.0, w * 0.005).toDouble());
  for (final l in leaves) {
    _leaf(c, Offset(w * l.$1, h * l.$2), l.$4, s.shortestSide * l.$3, _fill(l.$5), vein);
  }
  c.restore();
}
