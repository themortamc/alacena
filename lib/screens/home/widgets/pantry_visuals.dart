import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';

/// Helpers de presentación para insumos (emoji, textos de vencimiento).
abstract final class PantryVisuals {
  static String emojiFor(PantryItem item) =>
      Mocks.findInCatalog(item.name)?.emoji ?? item.category.emoji;

  static String emojiForName(String name) =>
      Mocks.findInCatalog(name)?.emoji ?? '🛒';

  /// "Hoy", "1 d", "Vencido".
  static String expiryShort(PantryItem item, DateTime today) {
    final d = item.daysToExpire(today);
    if (d == null) return '';
    if (d < 0) return 'Vencido';
    if (d == 0) return 'Hoy';
    return '$d d';
  }

  /// Texto largo y color para la etiqueta de vencimiento.
  static (String, Color)? expiryBadge(PantryItem item, DateTime today, {int warningDays = 3}) {
    final d = item.daysToExpire(today);
    if (d == null) return null;
    if (d < 0) return ('Vencido', AppColors.missing);
    if (d == 0) return ('Vence hoy', AppColors.missing);
    if (d <= warningDays) return ('Vence en $d ${d == 1 ? 'día' : 'días'}', AppColors.low);
    if (d <= 30) return ('$d días', AppColors.textSecondary);
    return null;
  }
}
