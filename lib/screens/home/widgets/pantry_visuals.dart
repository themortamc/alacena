
import '../../../models/models.dart';

/// Helpers de presentación para insumos (emoji, emoji).
abstract final class PantryVisuals {
  static String emojiFor(PantryItem item) =>
      Mocks.findInCatalog(item.name)?.emoji ?? item.category.emoji;

  static String emojiForName(String name) =>
      Mocks.findInCatalog(name)?.emoji ?? '🛒';

}
