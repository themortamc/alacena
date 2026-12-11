import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Encabezado de sección con título en negrita y texto auxiliar opcional.
class TipsSectionHeader extends StatelessWidget {
  const TipsSectionHeader({
    super.key,
    required this.title,
    this.trailing,
  });

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final trailingText = trailing?.trim();
    final hasTrailing = trailingText != null && trailingText.isNotEmpty;

    const titleStyle = TextStyle(
      fontSize: 17,
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: AppColors.textPrimary,
    );
    const trailingStyle = TextStyle(
      fontSize: 13,
      height: 1.3,
      fontWeight: FontWeight.w500,
      color: AppColors.textSecondary,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: titleStyle),
              ),
              if (hasTrailing) ...[
                const SizedBox(width: 12),
                Text(
                  trailingText,
                  textAlign: TextAlign.end,
                  style: trailingStyle,
                ),
              ],
            ],
          );
        }

        final maxTrailingWidth =
            (constraints.maxWidth - 12).clamp(0.0, double.infinity) * 0.42;

        return Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(title, style: titleStyle),
              ),
            ),
            if (hasTrailing) ...[
              const SizedBox(width: 12),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxTrailingWidth),
                child: Text(
                  trailingText,
                  textAlign: TextAlign.end,
                  style: trailingStyle,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
