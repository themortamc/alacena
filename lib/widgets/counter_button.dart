import 'package:cupertino_ui/cupertino_ui.dart';

import 'pressable.dart';

/// Botón redondo de 40 px para sumar o quitar en un contador diario.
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
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? color : color.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              size: 18,
              color: filled ? CupertinoColors.white : color,
            ),
          ),
        ),
      ),
    );
  }
}
