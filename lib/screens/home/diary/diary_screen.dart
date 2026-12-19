import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../../nutrition/nutrition_screen.dart';
import '../cubit/day_log_cubit.dart';
import '../hydration/hydration_card.dart';
import '../profile/profile_screen.dart';
import 'diary_cards.dart';
import '../scan_launcher.dart';
import '../widgets/meals_section.dart';

/// Lo que comiste cada día contra tus metas: el centro de la app para
/// seguir una definición sin pesar comida.
class DiaryScreen extends StatelessWidget {
  const DiaryScreen({super.key});

  Duration _d(int i) => Duration(milliseconds: 70 * i);

  @override
  Widget build(BuildContext context) {
    return AppleScaffold(
      title: 'Diario',
      trailing: const _ProfileButton(),
      onRefresh: () => context.read<DayLogCubit>().load(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverList.list(
            children: [
              FadeSlideIn(delay: _d(0), child: const _WeekSelectorCard()),
              const SizedBox(height: 12),
              FadeSlideIn(delay: _d(1), child: const DayRingsCard()),
              const SizedBox(height: 12),
              FadeSlideIn(delay: _d(2), child: const MacroPairRow()),
              const SizedBox(height: 12),
              FadeSlideIn(delay: _d(3), child: const _AddMealRow()),
              const SizedBox(height: 8),
              FadeSlideIn(delay: _d(4), child: const MealsSection()),
              const SizedBox(height: 12),
              FadeSlideIn(delay: _d(5), child: const WeekCard()),
              const SizedBox(height: 12),
              FadeSlideIn(delay: _d(6), child: const WeightCard()),
              const SizedBox(height: 12),
              FadeSlideIn(delay: _d(7), child: const HydrationCard()),
            ],
          ),
        ),
      ],
    );
  }
}

/// Perfil (metas, agua, IA) como el avatar de las apps de salud.
class _ProfileButton extends StatelessWidget {
  const _ProfileButton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Perfil',
      child: Pressable(
        onTap: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => const ProfileScreen()),
        ),
        child: Container(
          key: const Key('open-profile'),
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.surfaceMuted, shape: BoxShape.circle),
          child: Icon(CupertinoIcons.person_fill, size: 20, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _WeekSelectorCard extends StatelessWidget {
  const _WeekSelectorCard();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DayLogCubit, DayLogState>(
      buildWhen: (a, b) => a.selectedDay != b.selectedDay,
      builder: (context, state) => GlassCard(
        padding: const EdgeInsets.all(6),
        child: WeekSelector(
          days: state.week,
          selected: state.selectedDay,
          today: state.today,
          onSelected: context.read<DayLogCubit>().selectDay,
        ),
      ),
    );
  }
}

/// Dos formas de registrar: foto del plato (la IA estima) o un alimento de
/// la base con porciones caseras.
class _AddMealRow extends StatelessWidget {
  const _AddMealRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: PillButton(
            label: 'Foto del plato',
            icon: CupertinoIcons.camera_fill,
            expand: true,
            onPressed: () => context.read<ScanLauncher>().launch(context, ScanKind.mealPhoto),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: PillButton(
            label: 'Buscar alimento',
            icon: CupertinoIcons.search,
            primary: false,
            expand: true,
            onPressed: () => Navigator.of(context).push(
              CupertinoPageRoute<void>(builder: (_) => const NutritionScreen()),
            ),
          ),
        ),
      ],
    );
  }
}
