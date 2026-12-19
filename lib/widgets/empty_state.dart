import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/app_theme.dart';
import 'glass_card.dart';

/// Estado vacío/error con ícono, mensaje corto y acciones.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    this.icon = CupertinoIcons.tray,
    required this.title,
    required this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    // Ancho completo: dentro de un AnimatedSwitcher la tarjeta se encogía al texto.
    return SizedBox(
      width: double.infinity,
      child: GlassCard(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        children: [
          Icon(icon, size: 34, color: AppColors.textTertiary),
          const SizedBox(height: 12),
          Text(title, style: AppText.headline, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: AppText.footnote, textAlign: TextAlign.center),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: actions,
            ),
          ],
        ],
      ),
    ),
    );
  }
}
