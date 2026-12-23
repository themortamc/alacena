import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';

/// Resumen estilo apps de salud: anillo de calorías + 3 macros.
class HealthSummaryCard extends StatelessWidget {
  const HealthSummaryCard({super.key});

  static const _months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      builder: (context, state) {
        final consumed = state.consumed;
        final target = context.select(
          (ProfileCubit c) => c.state.settings.goals,
        );
        final day = state.selectedDay;
        return AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              Row(
                children: [
                  CalorieRing(
                    consumed: consumed.kcal,
                    target: target.kcal,
                    size: 116,
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('BALANCE DEL DÍA', style: AppType.eyebrow),
                        const SizedBox(height: 4),
                        Text(
                          state.isToday
                              ? 'Resumen de hoy'
                              : 'Resumen del ${day.day} ${_months[day.month - 1]}',
                          style: AppType.section,
                        ),
                        const SizedBox(height: 10),
                        _Row(
                          label: 'Consumido',
                          value: '${consumed.kcal} kcal',
                          color: AppColors.calories,
                        ),
                        const SizedBox(height: 6),
                        _Row(
                          label: 'Meta',
                          value: '${target.kcal} kcal',
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(height: 6),
                        _Row(
                          label: 'Comidas',
                          value: '${state.meals.length}',
                          color: AppColors.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: MacroTile(
                      label: 'Proteína',
                      grams: consumed.protein,
                      target: target.protein,
                      color: AppColors.protein,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MacroTile(
                      label: 'Carbos',
                      grams: consumed.carbs,
                      target: target.carbs,
                      color: AppColors.carbs,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: MacroTile(
                      label: 'Grasas',
                      grams: consumed.fat,
                      target: target.fat,
                      color: AppColors.fat,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 3,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: AppText.footnote)),
        Text(
          value,
          style: AppText.footnote.copyWith(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontFeatures: AppType.tabular,
          ),
        ),
      ],
    );
  }
}
