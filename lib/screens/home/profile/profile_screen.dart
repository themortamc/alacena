import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';


import '../../../models/models.dart';
import '../../../services/services.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/theme_controller.dart';
import '../../../widgets/widgets.dart';
import '../cubit/profile_cubit.dart';
import '../hydration/hydration_reminders.dart';

/// Perfil: metas diarias y preferencias que usa el resto de la app.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final s = state.settings;
        final cubit = context.read<ProfileCubit>();
        return AppleScaffold(
          eyebrow: 'Alacena',
          title: 'Perfil',
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              sliver: SliverList.list(
                children: [
                  FadeSlideIn(
                    child: _Header(
                      settings: s,
                      user: context.watch<AuthService>().currentUser,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 70),
                    child: _Section(
                      title: 'Metas diarias',
                      action: 'Restablecer',
                      onAction: cubit.resetGoals,
                      children: [
                        _GoalRow(label: 'Calorías', value: '${s.goals.kcal} kcal', color: AppColors.calories, kind: MacroKind.kcal),
                        _GoalRow(label: 'Proteína', value: '${s.goals.protein} g', color: AppColors.protein, kind: MacroKind.protein),
                        _GoalRow(label: 'Carbos', value: '${s.goals.carbs} g', color: AppColors.carbs, kind: MacroKind.carbs),
                        _GoalRow(label: 'Grasas', value: '${s.goals.fat} g', color: AppColors.fat, kind: MacroKind.fat),
                      ],
                    ),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 140),
                    child: _Section(
                      title: 'Cocina',
                      children: [
                        _Row(
                          title: 'Cocino para',
                          trailing: QuantityStepper(
                            label: s.householdSize == 1 ? '1 persona' : '${s.householdSize} personas',
                            onDecrement: () => cubit.setHouseholdSize(s.householdSize - 1),
                            onIncrement: () => cubit.setHouseholdSize(s.householdSize + 1),
                          ),
                        ),
                        _Row(
                          title: 'Dieta',
                          subtitle: s.diet.label,
                          trailing: Icon(CupertinoIcons.chevron_right, size: 18, color: AppColors.textTertiary),
                          onTap: () => _showDietSheet(context),
                        ),
                        _Row(
                          title: 'Ingredientes que evito',
                          subtitle: s.excludedIngredients.isEmpty
                              ? 'Ninguno'
                              : s.excludedIngredients.join(', '),
                          trailing: Icon(CupertinoIcons.chevron_right, size: 18, color: AppColors.textTertiary),
                          onTap: () => _showExcludedSheet(context),
                        ),
                        _Row(
                          title: 'Avisarme antes de vencer',
                          trailing: QuantityStepper(
                            label: s.expiryWarningDays == 1 ? '1 día' : '${s.expiryWarningDays} días',
                            onDecrement: () => cubit.setExpiryWarningDays(s.expiryWarningDays - 1),
                            onIncrement: () => cubit.setExpiryWarningDays(s.expiryWarningDays + 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 240),
                    child: _Section(
                      title: 'Hidratación',
                      children: [
                        _Row(
                          title: 'Meta diaria de agua',
                          trailing: QuantityStepper(
                            label: '${s.hydrationGoalMl} ml',
                            onDecrement: () => cubit.stepHydrationGoal(-1),
                            onIncrement: () => cubit.stepHydrationGoal(1),
                          ),
                        ),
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
                  FadeSlideIn(
                    delay: const Duration(milliseconds: 260),
                    child: _Section(
                      title: 'Cuenta',
                      children: [
                        _Row(
                          title: 'Datos de ejemplo',
                          subtitle: 'Lo que agregaste tú no se borra',
                          trailing: CupertinoSwitch(
                            value: s.demoData,
                            activeTrackColor: AppColors.primary,
                            onChanged: cubit.setDemoData,
                          ),
                        ),
                        _Row(
                          title: 'Cerrar sesión',
                          titleColor: AppColors.missing,
                          trailing: Icon(
                            CupertinoIcons.square_arrow_right,
                            size: 20,
                            color: AppColors.missing,
                          ),
                          onTap: () => _confirmLogout(context),
                        ),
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

Future<void> _showDietSheet(BuildContext context) {
  return showAppleSheet<void>(
    context: context,
    builder: (context, controller) => BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) => ListView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(16, 28, 16, 40),
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text('Tu dieta', style: AppText.title),
          ),
          for (final d in DietType.values)
            _Row(
              title: d.label,
              subtitle: d.aiNote.isEmpty ? 'Sin restricciones' : d.aiNote.replaceFirst(RegExp(r'^Dieta [^:]+: '), ''),
              trailing: Icon(
                d == state.settings.diet ? CupertinoIcons.checkmark_circle_fill : CupertinoIcons.circle,
                size: 22,
                color: d == state.settings.diet ? AppColors.primary : AppColors.textTertiary,
              ),
              onTap: () {
                context.read<ProfileCubit>().setDiet(d);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    ),
  );
}

Future<void> _showExcludedSheet(BuildContext context) {
  return showAppleSheet<void>(
    context: context,
    builder: (context, controller) => BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final excluded = state.settings.excludedIngredients;
        bool isOn(String name) => excluded.any((e) => IngredientName.sameIngredient(e, name));
        return ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 40),
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Text('Ingredientes que evito', style: AppText.title),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(4, 4, 4, 16),
              child: Text(
                'No te sugeriremos platos que los lleven.',
                style: AppText.footnote,
              ),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in Mocks.ingredientCatalog)
                  Pressable(
                    onTap: () => context.read<ProfileCubit>().toggleExcluded(c.name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: isOn(c.name) ? AppColors.missing : AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        border: Border.all(color: isOn(c.name) ? AppColors.missing : AppColors.border),
                      ),
                      child: Text(
                        c.name,
                        style: AppText.footnote.copyWith(
                          color: isOn(c.name) ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.settings, this.user});

  final ProfileSettings settings;
  final UserSession? user;

  @override
  Widget build(BuildContext context) {
    final guest = user == null || user!.isGuest;
    final name = guest ? 'Invitado' : user!.name.trim();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return GlassCard(
      strong: true,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.inverse,
              shape: BoxShape.circle,
            ),
            child: guest
                ? Icon(
                    CupertinoIcons.person_fill,
                    size: 24,
                    color: AppColors.onInverse,
                  )
                : Text(
                    initial,
                    style: AppText.title.copyWith(color: AppColors.onInverse),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.headline,
                ),
                const SizedBox(height: 2),
                Text(
                  '${settings.householdSize == 1 ? '1 persona' : '${settings.householdSize} personas'} · '
                  '${settings.diet.label} · ${settings.goals.kcal} kcal',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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

Future<void> _confirmLogout(BuildContext context) async {
  final ok = await showCupertinoDialog<bool>(
    context: context,
    builder: (ctx) => CupertinoAlertDialog(
      title: const Text('¿Cerrar sesión?'),
      content: const Text('Tu despensa se queda guardada en este dispositivo.'),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancelar'),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Cerrar sesión'),
        ),
      ],
    ),
  );
  if (ok == true && context.mounted) await context.read<AuthService>().logout();
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children, this.action, this.onAction});

  final String title;
  final List<Widget> children;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SectionHeader(title: title, actionLabel: action, onAction: onAction),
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
  const _Row({
    required this.title,
    this.subtitle,
    required this.trailing,
    this.onTap,
    this.titleColor,
  });

  final String title;
  final Color? titleColor;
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
                Text(title, style: AppText.body.copyWith(color: titleColor)),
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

enum _KeyProvider { gemini, groq }

/// Fila para cargar la clave de IA del usuario (queda guardada solo en este dispositivo).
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
