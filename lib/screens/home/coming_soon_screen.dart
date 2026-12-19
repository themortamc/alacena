import 'package:cupertino_ui/cupertino_ui.dart';

import '../../widgets/widgets.dart';

/// Pantalla temporal para tabs de otros módulos que aún no están listos.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({
    super.key,
    required this.title,
    this.icon = CupertinoIcons.hourglass,
    required this.message,
  });

  final String title;
  final IconData icon;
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
              icon: icon,
              title: 'Próximamente',
              message: message,
            ),
          ),
        ),
      ],
    );
  }
}
