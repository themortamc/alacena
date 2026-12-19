import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Selector semanal (L M X J V S D) con el día elegido resaltado.
class WeekSelector extends StatelessWidget {
  const WeekSelector({
    super.key,
    required this.days,
    required this.selected,
    required this.today,
    required this.onSelected,
  });

  final List<DateTime> days;
  final DateTime selected;
  final DateTime today;
  final ValueChanged<DateTime> onSelected;

  static const _initials = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Pressable(
              onTap: () => onSelected(day),
              child: _DayCell(
                initial: _initials[day.weekday - 1],
                number: day.day,
                selected: _sameDay(day, selected),
                isToday: _sameDay(day, today),
                isFuture: day.isAfter(today),
              ),
            ),
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.initial,
    required this.number,
    required this.selected,
    required this.isToday,
    required this.isFuture,
  });

  final String initial;
  final int number;
  final bool selected;
  final bool isToday;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    // El fondo del elegido es textPrimary (negro o blanco según el tema).
    final fg = selected
        ? AppColors.background
        : isFuture
            ? AppColors.textTertiary
            : AppColors.textPrimary;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: selected ? AppColors.textPrimary : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isToday && !selected ? AppColors.primary : Colors.transparent,
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          Text(initial, style: AppText.caption.copyWith(color: selected ? AppColors.background.withValues(alpha: 0.7) : AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text('$number', style: AppText.headline.copyWith(color: fg, fontSize: 16)),
        ],
      ),
    );
  }
}
