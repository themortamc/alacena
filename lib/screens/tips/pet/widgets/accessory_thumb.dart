import 'package:alacena/screens/tips/pet/widgets/accessory_painters.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_anchors.dart';
import 'package:material_ui/material_ui.dart';

/// Miniatura de un accesorio para el armario: dibuja el accesorio solo,
/// con [PetAnchors] sintéticos y encuadrado con zoom. Id desconocido: vacío.
class AccessoryThumb extends StatelessWidget {
  const AccessoryThumb({super.key, required this.accessoryId, this.size = 56});

  final String accessoryId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.surface;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _ThumbPainter(accessoryId, base),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.id, this.base);

  final String id;
  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    if (isBackgroundAccessory(id)) {
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(size.shortestSide * 0.2),
        ),
      );
      canvas.drawRect(
        Offset.zero & size,
        Paint()..color = base,
      );
      // Dos pasadas: a 56 px el fondo semitransparente necesita más cuerpo.
      paintBackground(canvas, size, id);
      paintBackground(canvas, size, id);
      canvas.restore();
      return;
    }

    final anchors = PetAnchors.forSize(const Size(200, 200));
    final focus = accessoryFocusRect(id, anchors);
    if (focus == null || focus.isEmpty) return;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / focus.width, size.height / focus.height);
    canvas.translate(-focus.left, -focus.top);
    paintWearable(canvas, id, anchors);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.id != id || old.base != base;
}
