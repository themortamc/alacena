import 'package:material_ui/material_ui.dart';

import '../../widgets/widgets.dart';

/// Pantalla temporal para tabs de otros módulos que aún no están listos.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    required this.emoji,
    required this.message,
  });

  final String title;
  final String emoji;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppleScaffold(
      title: title,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
          sliver: SliverToBoxAdapter(
            child: EmptyState(
              emoji: emoji,
              title: 'Próximamente',
              message: message,
            ),
          ),
        ),
      ],
    );
  }
}
