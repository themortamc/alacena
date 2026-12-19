import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Selector semanal (L M X J V S D) con el día elegido resaltado.
///
/// El día elegido usa la superficie invertida (`AppColors.inverse`) con su
/// texto de contraste (`AppColors.onInverse`), así el número se lee igual de
/// bien en modo claro (oscuro sobre claro) y en oscuro (café sobre crema).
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
  static const _names = [
    'lunes',
    'martes',
    'miércoles',
    'jueves',
    'viernes',
    'sábado',
    'domingo',
  ];

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final day in days)
          Expanded(
            child: Semantics(
              button: true,
              selected: _sameDay(day, selected),
              label: '${_names[day.weekday - 1]} ${day.day}',
              excludeSemantics: true,
              child: Pressable(
                onTap: () => onSelected(day),
                pressedScale: 0.96,
                child: _DayCell(
                  initial: _initials[day.weekday - 1],
                  number: day.day,
                  selected: _sameDay(day, selected),
                  isToday: _sameDay(day, today),
                  isFuture: day.isAfter(today),
                ),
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
    final numberColor = selected
        ? AppColors.onInverse
        : isFuture
        ? AppColors.textTertiary
        : AppColors.textPrimary;
    final initialColor = selected
        ? AppColors.onInverseMuted
        : AppColors.textTertiary;
    // Raya naranja bajo los días que ya pasaron, hoy y el día elegido; los
    // futuros van sin raya. Sobre la pastilla crema del modo oscuro se usa un
    // naranja más profundo para que contraste.
    final showBar = selected || !isFuture;
    final barColor = selected && AppColors.dark
        ? const Color(0xFFEA580C)
        : AppColors.dateMark;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      padding: const EdgeInsets.fromLTRB(0, 9, 0, 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.inverse : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isToday && !selected
              ? AppColors.primary.withValues(alpha: 0.45)
              : Colors.transparent,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            initial,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1.2,
              color: initialColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$number',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              height: 1.2,
              color: numberColor,
              fontFeatures: AppType.tabular,
            ),
          ),
          const SizedBox(height: 5),
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOut,
            width: 16,
            height: 2,
            decoration: BoxDecoration(
              color: showBar ? barColor : barColor.withValues(alpha: 0),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
