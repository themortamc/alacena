import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../services/services.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/theme_controller.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../diary/diary_cards.dart';
import '../home_widgets.dart';
import '../hydration/hydration_goal.dart';
import '../hydration/hydration_reminders.dart';
import '../setup/setup_screen.dart';

/// Perfil: metas, peso y gasto real, agua y ajustes de la app.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final s = state.settings;
        final cubit = context.read<ProfileCubit>();
        return AppleScaffold(
          title: 'Perfil',
          previousPageTitle: 'Diario',
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverList.list(
                children: [
                  FadeSlideIn(child: _Header(settings: s)),
                  const SizedBox(height: 12),
                  const FadeSlideIn(delay: Duration(milliseconds: 40), child: _BodyCard()),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 70),
                    child: _Section(
                      title: 'Metas diarias',
                      children: [
                        _GoalRow(label: 'Calorías', value: '${s.goals.kcal} kcal', color: AppColors.calories, kind: MacroKind.kcal),
                        _GoalRow(label: 'Proteína', value: '${s.goals.protein} g', color: AppColors.protein, kind: MacroKind.protein),
                        _GoalRow(label: 'Carbos', value: '${s.goals.carbs} g', color: AppColors.carbs, kind: MacroKind.carbs),
                        _GoalRow(label: 'Grasas', value: '${s.goals.fat} g', color: AppColors.fat, kind: MacroKind.fat),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                    child: Text(
                      'Todo se mueve junto: si cambias un macro, cambian las calorías; si cambias las calorías, se ajustan los carbos.',
                      style: AppText.footnote.copyWith(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const FadeSlideIn(delay: Duration(milliseconds: 160), child: WeightCard()),
                  const SizedBox(height: 8),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: _Section(
                      title: 'Hidratación',
                      children: [
                        const _WaterGoalRow(),
                        _Row(
                          title: 'Recordatorios',
                          subtitle: HydrationReminders.supported
                              ? 'Entre las 8:00 y las 22:00'
                              : 'Solo en la app de celular',
                          trailing: CupertinoSwitch(
                            value: s.hydrationReminders,
                            activeTrackColor: AppColors.primary,
                            onChanged: HydrationReminders.supported ? cubit.setHydrationReminders : null,
                          ),
                        ),
                        if (s.hydrationReminders)
                          _Row(
                            title: 'Cada cuánto',
                            trailing: QuantityStepper(
                              label: s.hydrationIntervalHours == 1 ? '1 hora' : '${s.hydrationIntervalHours} horas',
                              onDecrement: () => cubit.setHydrationInterval(s.hydrationIntervalHours - 1),
                              onIncrement: () => cubit.setHydrationInterval(s.hydrationIntervalHours + 1),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (HomeWidgetsSync.supported)
                    const FadeSlideIn(
                      delay: Duration(milliseconds: 240),
                      child: _Section(
                        title: 'Widgets',
                        children: [
                          _WidgetRow('Hoy', 'Anillos, lo que te queda, foto, agua y caminata', 'today'),
                          _WidgetRow('Planta de chorus', 'Tu semana: una flor por cada día en meta', 'chorus'),
                          _WidgetRow('Calorías', 'Un anillo grande con lo que te queda', 'calories'),
                          _WidgetRow('Semana', 'Calorías de los últimos 7 días', 'week'),
                          _WidgetRow('Peso', 'El último y cómo viene', 'weight'),
                          _WidgetRow('Agua y caminata', 'Suma sin abrir la app', 'counters'),
                          _WidgetRow('Foto', 'Un ícono: abre la cámara', 'photo'),
                          _WidgetRow('Agua', 'Un ícono: suma un vaso', 'water'),
                          _WidgetRow('Caminata', 'Un ícono: suma 10 minutos', 'walk'),
                          _WidgetRow('Entreno', 'Un ícono: repite tu último entreno', 'training'),
                        ],
                      ),
                    ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: _Section(
                      title: 'Apariencia',
                      children: [
                        ListenableBuilder(
                          listenable: ThemeController.instance,
                          builder: (context, _) => _Row(
                            title: 'Tema',
                            trailing: CupertinoSlidingSegmentedControl<String>(
                              groupValue: ThemeController.instance.mode,
                              children: const {
                                'system': Text('Auto'),
                                'light': Text('Claro'),
                                'dark': Text('Oscuro'),
                              },
                              onValueChanged: (v) {
                                if (v != null) ThemeController.instance.set(v);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 250),
                    child: _Section(
                      title: 'IA',
                      children: [
                        const _AiKeyRow(label: 'Clave de Gemini', provider: _KeyProvider.gemini),
                        const _AiKeyRow(label: 'Clave de Groq', provider: _KeyProvider.groq),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.settings});

  final ProfileSettings settings;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Text('🍳', style: TextStyle(fontSize: 28)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tu plan', style: AppText.headline),
                const SizedBox(height: 4),
                Text(
                  '${settings.goals.kcal} kcal · ${settings.goals.protein} g de proteína al día',
                  style: AppText.footnote,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SectionHeader(title: title),
        GlassCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: EdgeInsets.only(left: 14),
                    child: Divider(height: 0.5, thickness: 0.5, color: AppColors.border),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.title, this.subtitle, required this.trailing, this.onTap});

  final String title;
  final String? subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.body),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!, style: AppText.footnote.copyWith(fontSize: 12)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
    return onTap == null ? content : Pressable(onTap: onTap, pressedScale: 0.99, child: content);
  }
}

/// Peso, altura, edad y actividad; al tocarla se cambian y se recalcula todo.
class _BodyCard extends StatelessWidget {
  const _BodyCard();

  @override
  Widget build(BuildContext context) {
    final body = context.select((ProfileCubit c) => c.state.settings.body);
    final kg = context.select((DayLogCubit c) => c.state.latestWeight);
    return GlassCard(
      padding: EdgeInsets.zero,
      child: _Row(
        key: const Key('edit-body'),
        title: 'Tus datos',
        subtitle: body == null
            ? 'Cárgalos para calcular tus metas'
            : [
                if (kg != null) '${kg.toStringAsFixed(1).replaceAll('.', ',')} kg',
                '${body.heightCm} cm',
                '${body.age} años',
                body.movement.label,
              ].join(' · '),
        trailing: Icon(CupertinoIcons.chevron_right, size: 18, color: AppColors.textTertiary),
        onTap: () => Navigator.of(context).push(
          CupertinoPageRoute<void>(builder: (_) => const SetupScreen(editing: true)),
        ),
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({required this.label, required this.value, required this.color, required this.kind});

  final String label;
  final String value;
  final Color color;
  final MacroKind kind;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ProfileCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      child: Row(
        children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: AppText.body)),
          QuantityStepper(
            label: value,
            onDecrement: () => cubit.stepGoal(kind, -1),
            onIncrement: () => cubit.stepGoal(kind, 1),
          ),
        ],
      ),
    );
  }
}

/// Agrega un widget a la pantalla de inicio.
class _WidgetRow extends StatelessWidget {
  const _WidgetRow(this.title, this.subtitle, this.name);

  final String title;
  final String subtitle;
  final String name;

  @override
  Widget build(BuildContext context) {
    return _Row(
      title: title,
      subtitle: subtitle,
      trailing: Icon(CupertinoIcons.plus_circle_fill, size: 24, color: AppColors.calories),
      onTap: () async {
        final ok = await HomeWidgetsSync.pin(name);
        if (!ok && context.mounted) {
          showToast(context, 'Mantén presionada la pantalla de inicio y elige Widgets', icon: CupertinoIcons.square_grid_2x2);
        }
      },
    );
  }
}

enum _KeyProvider { gemini, groq }

/// Fila para cargar la clave de IA del usuario (queda guardada solo en este dispositivo).
/// Meta de agua calculada con el último peso del Diario.
class _WaterGoalRow extends StatelessWidget {
  const _WaterGoalRow();

  @override
  Widget build(BuildContext context) {
    final kg = context.select((DayLogCubit c) => c.state.latestWeight);
    return _Row(
      title: 'Meta diaria de agua',
      subtitle: kg == null
          ? 'Anota tu peso en el Diario para calcularla'
          : '${HydrationGoal.mlPerKg} ml por kg de tu peso (${kg.toStringAsFixed(1).replaceAll('.', ',')} kg)',
      trailing: Text(
        '${HydrationGoal.forWeight(kg)} ml',
        style: AppText.headline.copyWith(fontSize: 16, color: AppColors.ringWater),
      ),
    );
  }
}

class _AiKeyRow extends StatelessWidget {
  const _AiKeyRow({required this.label, required this.provider});

  final String label;
  final _KeyProvider provider;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<AiConfigService>();
    final current = provider == _KeyProvider.gemini ? config.geminiApiKey : config.groqApiKey;
    final has = current.trim().isNotEmpty;
    return _Row(
      title: label,
      subtitle: has ? 'Configurada' : 'Sin clave: se usa el modo demo',
      trailing: Icon(
        has ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.chevron_right,
        size: 20,
        color: has ? AppColors.primary : AppColors.textTertiary,
      ),
      onTap: () => _editKey(context, config, current),
    );
  }

  Future<void> _editKey(BuildContext context, AiConfigService config, String current) async {
    // Sin dispose: el diálogo aún anima su cierre y usaría un controller ya liberado.
    final controller = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label),
        content: TextField(
          controller: controller,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: const InputDecoration(hintText: 'Pega tu clave'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Guardar')),
        ],
      ),
    );
    if (value == null) return;
    await (provider == _KeyProvider.gemini
        ? config.update(geminiApiKey: value)
        : config.update(groqApiKey: value));
  }
}
