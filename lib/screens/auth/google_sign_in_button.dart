import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../capture/widgets/ui_kit.dart';

/// Botón oficial de acceso con Google adaptado al tema cálido de Alacena.
///
/// Usa superficie blanca (`#FFFFFF`), borde sutil (`#E6E1D6`) y la "G"
/// multicolor dibujada en vector para funcionar offline en Web y Android sin
/// agregar assets a `pubspec.yaml`.
class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({
    super.key,
    required this.onPressed,
    this.label = 'Continuar con Google',
    this.busy = false,
    this.height = 52,
  });

  final VoidCallback? onPressed;
  final String label;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final isDark =
        AppColors.dark || Theme.of(context).brightness == Brightness.dark;
    // En modo oscuro destaca en blanco limpio (estilo Google/Apple); en claro
    // usa superficie blanca con borde sutil del tema.
    const bgColor = Color(0xFFFFFFFF);
    const fgColor = Color(0xFF18181B);
    final borderColor = isDark ? Colors.transparent : AppColors.border;

    final textStyle = (Theme.of(context).textTheme.labelLarge ??
            const TextStyle())
        .copyWith(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: fgColor,
    );

    final side = BorderSide(color: borderColor, width: 1.2);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(kControlRadius),
      side: side,
    );

    final content = busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const GoogleLogoMark(size: 20),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle,
                ),
              ),
            ],
          );

    final button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(kControlRadius),
        boxShadow: enabled
            ? [
                BoxShadow(
                  color: isDark
                      ? const Color(0x33000000)
                      : const Color(0x0F000000),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: OutlinedButton(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          backgroundColor: bgColor,
          disabledBackgroundColor: bgColor.withValues(alpha: 0.7),
          foregroundColor: fgColor,
          minimumSize: Size.fromHeight(height),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: shape,
          side: side,
          elevation: 0,
        ),
        child: content,
      ),
    );

    return Semantics(
      button: true,
      label: busy ? '$label, cargando' : label,
      child: PressScale(enabled: enabled, child: button),
    );
  }
}

/// Ícono vectorial multicolor oficial de la "G" de Google.
class GoogleLogoMark extends StatelessWidget {
  const GoogleLogoMark({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _GoogleLogoPainter()),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final stroke = s * 0.21;
    final rect = Rect.fromLTWH(
      (size.width - s) / 2 + stroke / 2,
      (size.height - s) / 2 + stroke / 2,
      s - stroke,
      s - stroke,
    );

    Paint arcPaint(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..isAntiAlias = true;

    // Rojo (parte superior izquierda a superior derecha)
    canvas.drawArc(
      rect,
      _deg(-146),
      _deg(104),
      false,
      arcPaint(_red),
    );
    // Amarillo (izquierda)
    canvas.drawArc(
      rect,
      _deg(146),
      _deg(70),
      false,
      arcPaint(_yellow),
    );
    // Verde (inferior)
    canvas.drawArc(
      rect,
      _deg(36),
      _deg(112),
      false,
      arcPaint(_green),
    );
    // Azul (derecha inferior hasta el centro)
    canvas.drawArc(
      rect,
      _deg(-6),
      _deg(44),
      false,
      arcPaint(_blue),
    );

    // Barra horizontal azul característica de la "G"
    final barPaint = Paint()
      ..color = _blue
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final centerY = size.height / 2;
    final barRect = Rect.fromLTWH(
      size.width * 0.51,
      centerY - stroke * 0.46,
      size.width * 0.47,
      stroke * 0.92,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, Radius.circular(stroke * 0.14)),
      barPaint,
    );
  }

  static double _deg(double degrees) => degrees * math.pi / 180;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
