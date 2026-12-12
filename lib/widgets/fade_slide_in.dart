import 'package:cupertino_ui/cupertino_ui.dart';

/// Entrada suave (aparece + sube 12 px en 300 ms). Úsalo con [delay]
/// creciente para animaciones escalonadas de listas y tarjetas. Si el sistema
/// pide reducir movimiento, solo hace el fundido.
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 12,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      Future<void>.delayed(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final move = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: move
            ? Transform.translate(
                offset: Offset(0, widget.offset * (1 - _curve.value)),
                child: child,
              )
            : child,
      ),
      child: widget.child,
    );
  }
}

/// Navega con la transición iOS: deslizar desde el borde para volver y
/// título grande que se anima hacia el botón "atrás".
Future<T?> pushApple<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
}) {
  return Navigator.of(context).push<T>(
    CupertinoPageRoute<T>(title: title, builder: builder),
  );
}
