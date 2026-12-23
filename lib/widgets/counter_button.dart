import 'package:cupertino_ui/cupertino_ui.dart';

import 'pressable.dart';

/// Botón redondo para sumar o quitar en un contador diario. Se ve de 46 px y
/// responde en 56 (unos 9 mm): lo que necesita el pulgar con una sola mano
/// (Parhi, Karlson y Bederson, 2006).
class CounterButton extends StatelessWidget {
  const CounterButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onPressed,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.4,
          duration: const Duration(milliseconds: 150),
          child: Container(
            width: 46,
            height: 46,
            margin: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? color : color.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              size: 21,
              color: filled ? CupertinoColors.white : color,
            ),
          ),
        ),
      ),
    );
  }
}
