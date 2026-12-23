import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_card.dart';
import 'pressable.dart';

/// Fila de lo que se anota cada día: ícono, título, detalle y sus botones.
/// Tocar la fila abre [onTap] (elegir el valor exacto).
class DayRow extends StatelessWidget {
  const DayRow({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.buttons,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final List<Widget> buttons;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: onTap != null,
              child: Pressable(
                onTap: onTap,
                pressedScale: 0.98,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 9, 4, 9),
                  child: Row(
                    children: [
                      IconTile(icon: icon, color: color),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: AppType.label.copyWith(fontSize: 16)),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: AppText.footnote.copyWith(fontSize: 12.5, fontFeatures: AppType.tabular),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ...buttons,
        ],
      ),
    );
  }
}
