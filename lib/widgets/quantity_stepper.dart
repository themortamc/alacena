import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Control − valor + para cantidades.
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.label,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String label;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(icon: CupertinoIcons.minus, onTap: onDecrement, label: 'Disminuir'),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
            child: ConstrainedBox(
              key: ValueKey(label),
              constraints: const BoxConstraints(minWidth: 56),
              child: Text(label, textAlign: TextAlign.center, style: AppText.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            ),
          ),
          _StepButton(icon: CupertinoIcons.plus, onTap: onIncrement, label: 'Aumentar'),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap, required this.label});

  final IconData icon;
  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.85,
        child: SizedBox(
          width: 40,
          height: 36,
          child: Icon(icon, size: 16, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
