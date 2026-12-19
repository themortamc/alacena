import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/glass_background.dart';
import '../../../widgets/glass_card.dart';
import '../../../widgets/responsive_shell.dart';

/// Piezas visuales compartidas por las pantallas de Anne (auth + capture).
///
/// Valores tomados de la guía Better UI:
/// - Botón presionado: escala 0.96 en 150 ms con ease-out (nunca si está
///   deshabilitado).
/// - Entradas escalonadas: 100 ms entre elementos; opacidad, blur de 4 px y
///   12 px de desplazamiento vertical en 300 ms con ease-out.
/// - Cambio de ícono de estado: escala 0.25 → 1, opacidad 0 → 1 y blur
///   4 px → 0 en 300 ms con cubic-bezier(0.2, 0, 0, 1).
/// - Con "reducir movimiento" activo solo queda el fundido de opacidad.

const Cubic kEaseEmphasized = Cubic(0.2, 0, 0, 1);
const Duration kPressDuration = Duration(milliseconds: 150);
const Duration kEnterDuration = Duration(milliseconds: 300);
const Duration kStaggerStep = Duration(milliseconds: 100);

/// Radio de inputs y botones sueltos (no anidados dentro de tarjetas).
const double kControlRadius = 14;

/// Tarjeta de 20 px con padding de 12 px → radio interno 8 px
/// (radio externo = radio interno + padding).
const double kCardRadius = 20;
const double kCardInnerPadding = 12;
const double kCardInnerRadius = 8;

bool reduceMotionOf(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Contorno de 1 px para imágenes de contenido (negro al 10 % en modo claro,
/// blanco al 10 % en modo oscuro; nunca tintado con el color de marca).
Color imageOutlineColor(BuildContext context) {
  final isDark =
      AppColors.dark || Theme.of(context).brightness == Brightness.dark;
  return (isDark ? Colors.white : Colors.black).withValues(alpha: 0.1);
}

/// Sombras en capas de Better UI para elevación (anillo + elevación + ambiente
/// en modo claro; anillo blanco sutil en modo oscuro).
List<BoxShadow> betterSurfaceShadows(BuildContext context) {
  final isDark =
      AppColors.dark || Theme.of(context).brightness == Brightness.dark;
  if (isDark) {
    return [
      BoxShadow(
        color: Colors.white.withValues(alpha: 0.08),
        blurRadius: 0,
        spreadRadius: 1,
      ),
    ];
  }
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 0,
      spreadRadius: 1,
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      blurRadius: 2,
      spreadRadius: -1,
      offset: const Offset(0, 1),
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.04),
      blurRadius: 4,
      offset: const Offset(0, 2),
    ),
  ];
}

/// Escala el hijo a 0.96 mientras se presiona.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !reduceMotionOf(context);
    return Listener(
      onPointerDown: active ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: active && _pressed ? 0.96 : 1,
        duration: kPressDuration,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Entrada escalonada para momentos poco frecuentes (primera carga, éxito).
class StaggeredEntrance extends StatefulWidget {
  const StaggeredEntrance({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    final delay = kStaggerStep * widget.index;
    final total = delay + kEnterDuration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = delay.inMicroseconds / total.inMicroseconds;
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOut),
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    return AnimatedBuilder(
      animation: _progress,
      child: widget.child,
      builder: (context, child) {
        final t = _progress.value;
        Widget result = Opacity(opacity: t, child: child);
        if (!reduce && t < 1) {
          result = Transform.translate(
            offset: Offset(0, 12 * (1 - t)),
            child: _blur(4 * (1 - t), result),
          );
        }
        return result;
      },
    );
  }
}

/// Transición para `AnimatedSwitcher` al cambiar un ícono de estado.
AnimatedSwitcherTransitionBuilder statusIconTransition({required bool reduce}) {
  return (child, animation) {
    final curved = CurvedAnimation(parent: animation, curve: kEaseEmphasized);
    if (reduce) return FadeTransition(opacity: curved, child: child);
    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) {
        final t = curved.value.clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.scale(
            scale: 0.25 + 0.75 * t,
            child: _blur(4 * (1 - t), child!),
          ),
        );
      },
    );
  };
}

Widget _blur(double sigma, Widget child) {
  if (sigma < 0.01) return child;
  return ImageFiltered(
    imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
    child: child,
  );
}

/// Decoración de inputs: superficie del tema y borde visible (contraste 3:1),
/// con soporte para modo claro y modo oscuro y foco en verde.
InputDecoration alacenaInputDecoration({
  required String label,
  String? hint,
  String? helper,
  String? error,
  Widget? prefixIcon,
  Widget? suffixIcon,
  String? prefixText,
}) {
  final restBorderColor =
      AppColors.dark ? const Color(0xFF525B54) : const Color(0xFFA8A29E);
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(kControlRadius),
        borderSide: BorderSide(color: color, width: width),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 2,
    errorText: error,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    prefixText: prefixText,
    filled: true,
    fillColor: AppColors.surface,
    border: border(restBorderColor),
    enabledBorder: border(restBorderColor),
    focusedBorder: border(AppColors.primary, 2),
  );
}

/// Botón principal de ancho completo con escala al presionar (0.96 en 150 ms),
/// alineación óptica de ícono y spinner.
class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.tonal = false,
    this.color,
    this.height = 52,
    this.staticPress = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool tonal;
  final Color? color;
  final double height;
  final bool staticPress;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(kControlRadius),
    );
    // Alineación óptica: 2 px menos de padding del lado del ícono.
    final padding = icon != null && !busy
        ? const EdgeInsetsDirectional.fromSTEB(18, 0, 20, 0)
        : const EdgeInsets.symmetric(horizontal: 20);
    final style = (tonal
            ? FilledButton.styleFrom(shape: shape, padding: padding)
            : FilledButton.styleFrom(
                shape: shape,
                padding: padding,
                backgroundColor: color ?? AppColors.primary,
                foregroundColor: Colors.white,
              ))
        .copyWith(
      minimumSize: WidgetStatePropertyAll(Size.fromHeight(height)),
      // Hereda la fuente del tema (si Natanael cambia la letra, se aplica aquí).
      textStyle: WidgetStatePropertyAll(
        (Theme.of(context).textTheme.labelLarge ?? const TextStyle())
            .copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    );

    final content = busy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: tonal ? null : Colors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                const SizedBox(width: 8),
              ],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );

    final button = tonal
        ? FilledButton.tonal(
            onPressed: enabled ? onPressed : null,
            style: style,
            child: content,
          )
        : FilledButton(
            onPressed: enabled ? onPressed : null,
            style: style,
            child: content,
          );

    return Semantics(
      label: busy ? '$label, cargando' : null,
      child: PressScale(enabled: enabled && !staticPress, child: button),
    );
  }
}

/// Mensaje de error anunciado por lectores de pantalla.
class InlineError extends StatelessWidget {
  const InlineError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Semantics(
      liveRegion: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

/// Título de sección dentro de una tarjeta o formulario.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
    );
  }
}

// ---------------------------------------------------------------------------
// Estilo del equipo: fondo con manchas de color + tarjetas de vidrio.
// ---------------------------------------------------------------------------

/// Página con el fondo del equipo (`GlassBackground`) y barra transparente.
/// Ya incluye `ResponsiveShell`.
class GlassPage extends StatelessWidget {
  const GlassPage({
    super.key,
    this.title,
    required this.body,
    this.bottomBar,
  });

  final String? title;
  final Widget body;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    return ResponsiveShell(
      child: GlassBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: title == null
              ? null
              : AppBar(
                  title: Text(
                    title!,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  centerTitle: true,
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  scrolledUnderElevation: 0,
                ),
          body: body,
          bottomNavigationBar: bottomBar,
        ),
      ),
    );
  }
}

/// Tarjeta de vidrio del equipo con el padding de las pantallas de Anne.
/// Sin blur por defecto: es costoso en móvil y el fondo ya da el color.
class AnneCard extends StatelessWidget {
  const AnneCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      blur: false,
      strong: true,
      tint: tint,
      padding: padding,
      child: child,
    );
  }
}

/// Cifra que sube contando hasta [value] (momento poco frecuente: resultado).
class CountUpText extends StatelessWidget {
  const CountUpText({
    super.key,
    required this.value,
    this.decimals = 0,
    this.prefix = '',
    this.suffix = '',
    this.style,
  });

  final double value;
  final int decimals;
  final String prefix;
  final String suffix;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final text = '$prefix${value.toStringAsFixed(decimals)}$suffix';
    return Semantics(
      label: text,
      child: ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: reduce ? value : 0, end: value),
          duration: reduce ? Duration.zero : const Duration(milliseconds: 900),
          curve: kEaseEmphasized,
          builder: (context, v, _) => Text(
            '$prefix${v.toStringAsFixed(decimals)}$suffix',
            style: (style ?? const TextStyle()).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

/// Anillo de progreso con extremos redondeados.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.color,
    this.trackColor,
    this.size = 120,
    this.stroke = 12,
    this.child,
  });

  final double value;
  final Color color;
  final Color? trackColor;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          value: value,
          color: color,
          trackColor: trackColor ?? AppColors.track,
          stroke: stroke,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.color,
    required this.trackColor,
    required this.stroke,
  });

  final double value;
  final Color color;
  final Color trackColor;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = trackColor;
    canvas.drawArc(rect, 0, 6.283185307179586, false, track);
    if (value <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      rect,
      -1.5707963267948966,
      6.283185307179586 * value.clamp(0, 1),
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.color != color ||
      old.trackColor != trackColor ||
      old.stroke != stroke;
}

/// Color e ícono de cada agente, con la paleta del equipo.
({Color color, IconData icon}) agentStyle(String id) => switch (id) {
      'vision' => (color: AppColors.primary, icon: Icons.eco_outlined),
      'nutrition' => (
          color: AppColors.calories,
          icon: Icons.restaurant_menu_outlined
        ),
      'shopping' || 'prices' => (
          color: AppColors.cameraAccent,
          icon: Icons.shopping_cart_outlined
        ),
      'habit' || 'habits' => (
          color: AppColors.carbs,
          icon: Icons.local_fire_department_outlined
        ),
      _ => (color: AppColors.primary, icon: Icons.auto_awesome_outlined),
    };

/// Barra inferior de vidrio esmerilado para la acción principal.
class GlassBottomBar extends StatelessWidget {
  const GlassBottomBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.glassFillStrong,
            border: Border(top: BorderSide(color: AppColors.glassStroke)),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, children: children),
          ),
        ),
      ),
    );
  }
}
