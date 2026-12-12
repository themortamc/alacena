import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';

/// Lista de comidas del día seleccionado.
class MealsSection extends StatelessWidget {
  const MealsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      builder: (context, state) {
        final Widget content;
        if (state.loading) {
          content = const Padding(
            key: ValueKey('loading'),
            padding: EdgeInsets.all(24),
            child: CupertinoActivityIndicator(),
          );
        } else if (state.meals.isEmpty) {
          final future = state.selectedDay.isAfter(state.today);
          content = EmptyState(
            key: const ValueKey('empty'),
            icon: future ? CupertinoIcons.calendar : CupertinoIcons.camera,
            title: future ? 'Aún no llega este día' : 'Sin comidas registradas',
            message: future
                ? 'Aquí verás lo que comas ese día.'
                : 'Escanea tu plato con la cámara para registrarlo.',
          );
        } else {
          content = Column(
            key: ValueKey(state.selectedDay),
            children: [
              for (final m in state.meals) ...[
                _MealTile(meal: m),
                const SizedBox(height: 8),
              ],
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionRow(
              title: state.isToday ? 'Comidas de hoy' : 'Comidas del día',
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              child: content,
            ),
          ],
        );
      },
    );
  }
}

class _MealTile extends StatelessWidget {
  const _MealTile({required this.meal});

  final MealEntry meal;

  @override
  Widget build(BuildContext context) {
    final t = meal.eatenAt;
    final time =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 44,
            child: Center(
              child: Text(
                meal.emoji,
                style: const TextStyle(fontSize: 34, height: 1),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.name, style: AppType.label.copyWith(fontSize: 15.5)),
                const SizedBox(height: 2),
                Text(
                  '${meal.type.label} · $time',
                  style: AppText.footnote.copyWith(fontSize: 12.5),
                ),
                const SizedBox(height: 4),
                Text(
                  meal.macros.compactLabel,
                  style: AppText.caption.copyWith(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    fontFeatures: AppType.tabular,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
