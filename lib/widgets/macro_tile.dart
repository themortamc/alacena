import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Mini-tarjeta de macro (Proteína / Carbos / Grasas) con barra animada.
class MacroTile extends StatelessWidget {
  const MacroTile({
    super.key,
    required this.label,
    required this.grams,
    required this.target,
    required this.color,
    this.blur = false,
  });

  final String label;
  final int grams;
  final int target;
  final Color color;
  final bool blur;

  @override
  Widget build(BuildContext context) {
    final progress = target == 0 ? 0.0 : (grams / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: AppText.caption),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$grams',
                  style: AppText.headline.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: AppType.tabular,
                  ),
                ),
                TextSpan(
                  text: ' / ${target}g',
                  style: AppText.footnote.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: SizedBox(
              height: 6,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: ColoredBox(color: color.withValues(alpha: 0.15)),
                  ),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: v,
                      child: ColoredBox(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
