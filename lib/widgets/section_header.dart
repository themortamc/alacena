import 'package:cupertino_ui/cupertino_ui.dart';

import '../theme/app_theme.dart';

/// Título de sección.
class SectionHeader extends StatelessWidget {
  const SectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
      child: Text(title, style: AppText.title.copyWith(fontSize: 20)),
    );
  }
}
