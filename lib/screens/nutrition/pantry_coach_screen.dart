import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/apple_scaffold.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/pressable.dart';
import '../../widgets/responsive_shell.dart';
import '../../widgets/section_header.dart';
import '../../widgets/status_pill.dart';
import '../home/cubit/pantry_cubit.dart';
import '../home/cubit/profile_cubit.dart';
import '../home/pantry/catalog_sheet.dart';
import '../home/scan_launcher.dart';
import 'data/nutrition_profile_store.dart';
import 'domain/food_item.dart';
import 'domain/nutrition_target.dart';
import 'domain/pantry_coach_engine.dart';
import 'domain/personalization_engine.dart';
import 'food_detail_screen.dart';
import 'macro_calculator_screen.dart';
import 'utils/nutrition_format.dart';

/// "Aprovecha tu despensa": cruza lo que el usuario tiene en casa con la base
/// USDA y su plan, muestra qué le conviene comer primero, qué puede comer con
/// medida y cómo evitar que la comida se pierda.
class PantryCoachScreen extends StatefulWidget {
  const PantryCoachScreen({super.key, this.store, this.clock});

  /// Persistencia del plan y las notas. En pruebas se inyecta una en memoria.
  final NutritionProfileStore? store;

  /// Reloj inyectable para pruebas de vencimientos.
  final DateTime Function()? clock;

  @override
  State<PantryCoachScreen> createState() => _PantryCoachScreenState();
}

class _PantryCoachScreenState extends State<PantryCoachScreen> {
  late final NutritionProfileStore _store =
      widget.store ?? const LocalNutritionProfileStore();
  late final DateTime Function() _clock = widget.clock ?? DateTime.now;
  late final PantryCoachEngine _engine = PantryCoachEngine();

  final _notesController = TextEditingController();

  NutritionTarget? _planTarget;
  String _analyzedNotes = '';

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadPreferences() async {
    final target = await _store.loadTarget();
    final notes = await _store.loadPersonalization();
    if (!mounted) return;
    setState(() {
      _planTarget = target;
      _analyzedNotes = notes;
      _notesController.text = notes;
    });
  }

  Future<void> _reloadPlan() async {
    final target = await _store.loadTarget();
    if (!mounted) return;
    setState(() => _planTarget = target);
  }

  Future<void> _applyNotes(String value) async {
    final clean = value.trim();
    FocusScope.of(context).unfocus();
    setState(() => _analyzedNotes = clean);
    try {
      await _store.savePersonalization(clean);
    } catch (_) {
      // El texto queda aplicado en esta visita aunque no se pueda guardar.
    }
  }

  Future<void> _openCalculator() async {
    await Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => const MacroCalculatorScreen()),
    );
    await _reloadPlan();
  }

  Future<void> _scanPantry() async {
    final launcher = context.read<ScanLauncher>();
    await launcher.launch(context, ScanKind.pantryPhoto);
  }

  Future<void> _openCatalog() => showCatalogSheet(context);

  void _openFood(FoodItem food) {
    Navigator.of(context).push(
      CupertinoPageRoute<void>(builder: (_) => FoodDetailScreen(food: food)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveShell(
      child: AppleScaffold(
        title: 'Aprovecha tu despensa',
        previousPageTitle: 'Nutrición',
        onRefresh: _loadPreferences,
        trailing: NavBarAction(
          icon: CupertinoIcons.camera,
          semanticLabel: 'Escanear despensa',
          onPressed: _scanPantry,
        ),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cocina con lo que ya tienes.',
                    style: AppText.title.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ordenamos tu despensa por vencimiento y cruzamos cada '
                    'alimento con tus macros, tu dieta y lo que te importa. '
                    'Todo con la ficha nutricional real de la base USDA.',
                    style: AppText.footnote.copyWith(height: 1.4),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            sliver: SliverToBoxAdapter(
              child: BlocBuilder<ProfileCubit, ProfileState>(
                builder: (context, profileState) => BlocBuilder<PantryCubit, PantryState>(
                  builder: (context, pantryState) =>
                      _buildContent(profileState.settings, pantryState),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(ProfileSettings profile, PantryState pantryState) {
    final target = _planTarget ??
        NutritionTarget.fromGoals(
          kcal: profile.goals.kcal,
          protein: profile.goals.protein,
          carbs: profile.goals.carbs,
          fat: profile.goals.fat,
        );
    final result = _engine.analyze(
      items: pantryState.items,
      profile: profile,
      target: target,
      personalizationNotes: _analyzedNotes,
      today: _clock(),
    );
    final personalization = PersonalizationEngine.analyze(_analyzedNotes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TargetCard(
          target: target,
          onEdit: _openCalculator,
        ),
        const SizedBox(height: 12),
        _buildPersonalizationCard(personalization),
        if (pantryState.status == PantryStatus.loading) ...[
          const SizedBox(height: 16),
          const Center(child: CupertinoActivityIndicator()),
        ] else if (pantryState.items.isEmpty) ...[
          const SizedBox(height: 16),
          _buildEmptyPantry(),
        ] else ...[
          const SizedBox(height: 18),
          _buildInventory(pantryState.items, profile, result.expiringNames),
          if (result.expiringNames.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ExpiringBanner(names: result.expiringNames),
          ],
          const SizedBox(height: 20),
          _buildRecommendations(result),
          const SizedBox(height: 18),
          _buildLessRecommended(result),
          if (result.filtered.isNotEmpty) ...[
            const SizedBox(height: 18),
            _buildFiltered(result),
          ],
          if (result.expired.isNotEmpty) ...[
            const SizedBox(height: 18),
            _buildExpired(result),
          ],
          if (result.noData.isNotEmpty) ...[
            const SizedBox(height: 18),
            _buildNoData(result),
          ],
          if (result.mealIdeas.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildMealIdeas(result.mealIdeas),
          ],
          if (result.wasteTips.isNotEmpty) ...[
            const SizedBox(height: 20),
            _buildWasteTips(result.wasteTips),
          ],
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Plan y personalización
  // ---------------------------------------------------------------------------

  Widget _buildPersonalizationCard(PersonalizationAnalysis analysis) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('✨', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '¿Hay algo que quieras cuidar?',
                  style: AppText.headline.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Escríbelo con tus palabras: "tengo el pelo seco", "quiero cuidar '
            'mi piel", "me cuesta la digestión". Lo convertimos en nutrientes '
            'concretos, sin diagnósticos.',
            style: AppText.footnote.copyWith(height: 1.4),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: TextField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              textInputAction: TextInputAction.done,
              onSubmitted: _applyNotes,
              style: AppText.body,
              decoration: InputDecoration(
                hintText: 'Ej. tengo el pelo seco y quiero más hierro…',
                hintStyle: AppText.footnote,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              PillButton(
                label: 'Aplicar',
                icon: CupertinoIcons.sparkles,
                onPressed: () => _applyNotes(_notesController.text),
              ),
              const SizedBox(width: 8),
              PillButton(
                label: 'Limpiar',
                primary: false,
                onPressed: () {
                  _notesController.clear();
                  _applyNotes('');
                },
              ),
            ],
          ),
          if (analysis.hasFocus) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final focus in analysis.focuses)
                  StatusPill(
                    label: '${focus.emoji} ${focus.label}',
                    color: AppColors.primary,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(analysis.summary, style: AppText.caption.copyWith(height: 1.4)),
          ] else if (analysis.hasNotes) ...[
            const SizedBox(height: 8),
            Text(analysis.summary, style: AppText.caption.copyWith(height: 1.4)),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Despensa
  // ---------------------------------------------------------------------------

  Widget _buildEmptyPantry() {
    return EmptyState(
      emoji: '🧺',
      title: 'Tu despensa está vacía',
      message: 'Escanea una foto de tu alacena o refrigerador y detectaremos '
          'los alimentos. También puedes agregarlos del catálogo.',
      actions: [
        PillButton(
          label: 'Escanear despensa',
          icon: CupertinoIcons.camera,
          onPressed: _scanPantry,
        ),
        PillButton(
          label: 'Elegir del catálogo',
          primary: false,
          icon: CupertinoIcons.cart,
          onPressed: _openCatalog,
        ),
      ],
    );
  }

  Widget _buildInventory(
    List<PantryItem> items,
    ProfileSettings profile,
    List<String> expiringNames,
  ) {
    final ordered = List<PantryItem>.of(items)
      ..sort((a, b) {
        final ea = a.expiresAt;
        final eb = b.expiresAt;
        if (ea != null && eb != null) {
          final byDate = ea.compareTo(eb);
          if (byDate != 0) return byDate;
        } else if (ea != null) {
          return -1;
        } else if (eb != null) {
          return 1;
        }
        return a.normalizedName.compareTo(b.normalizedName);
      });
    final visible = ordered.take(10).toList();
    final today = _clock();

    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Lo que tienes',
            actionLabel: items.length > 10 ? '${items.length} alimentos' : null,
          ),
          Text(
            'Ordenado por lo que vence primero. Aviso a los '
            '${profile.expiryWarningDays} días o menos.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          for (final item in visible) ...[
            _PantryRow(item: item, today: today),
            if (item != visible.last) Divider(height: 14, color: AppColors.divider),
          ],
          if (items.length > visible.length) ...[
            const SizedBox(height: 8),
            Text(
              'Y ${items.length - visible.length} alimentos más en tu despensa.',
              style: AppText.caption,
            ),
          ],
          if (expiringNames.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'Prioriza: ${expiringNames.take(3).join(', ')}.',
              style: AppText.caption.copyWith(color: AppColors.low),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Recomendaciones
  // ---------------------------------------------------------------------------

  Widget _buildRecommendations(PantryCoachResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Puedes comer esto'),
        Text(
          'Buen encaje con tus ${formatThousands(result.target.kcal)} kcal y '
          'tus macros. Si algo vence pronto, aparece primero.',
          style: AppText.caption.copyWith(height: 1.4),
        ),
        const SizedBox(height: 10),
        if (result.recommended.isEmpty)
          _InfoCard(
            emoji: '🥣',
            text: 'Todavía no hay alimentos que encajen del todo. Revisa los '
                '"menos recomendados" o agrega una proteína o verdura.',
          )
        else
          for (final insight in result.recommended)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _InsightCard(
                insight: insight,
                onTap: insight.food == null
                    ? null
                    : () => _openFood(insight.food!),
              ),
            ),
      ],
    );
  }

  Widget _buildLessRecommended(PantryCoachResult result) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Menos recomendados, pero también buenos'),
        Text(
          'No están prohibidos: aportan energía y nutrientes. Te explicamos '
          'por qué conviene medir la porción o combinarlos mejor.',
          style: AppText.caption.copyWith(height: 1.4),
        ),
        const SizedBox(height: 10),
        if (result.lessRecommended.isEmpty)
          _InfoCard(
            emoji: '⚖️',
            text: 'Hoy no hay alimentos para moderar. Aprovecha los '
                'recomendados y lo que está por vencer.',
          )
        else
          for (final insight in result.lessRecommended)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _InsightCard(
                insight: insight,
                onTap: insight.food == null
                    ? null
                    : () => _openFood(insight.food!),
              ),
            ),
      ],
    );
  }

  Widget _buildFiltered(PantryCoachResult result) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(CupertinoIcons.exclamationmark_triangle,
                  size: 17, color: AppColors.missing),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Fuera de tu plan',
                  style: AppText.headline.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Los filtramos por tu dieta o por los ingredientes que evitas. No '
            'los recomendamos, pero te decimos exactamente por qué.',
            style: AppText.caption.copyWith(height: 1.4),
          ),
          const SizedBox(height: 8),
          for (final insight in result.filtered)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(insight.item.category.emoji,
                      style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${insight.displayName}: ${insight.filterReason ?? insight.reasons.join(' ')}',
                      style: AppText.footnote.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildExpired(PantryCoachResult result) {
    return _InfoCard(
      emoji: '🗑️',
      title: 'Revisa lo vencido',
      text: result.expired.map((i) => i.displayName).join(', '),
      color: AppColors.missing,
    );
  }

  Widget _buildNoData(PantryCoachResult result) {
    return _InfoCard(
      emoji: '🔎',
      title: 'Sin ficha USDA',
      text: 'No inventamos macros para: '
          '${result.noData.map((i) => i.displayName).join(', ')}.',
    );
  }

  Widget _buildMealIdeas(List<MealIdea> ideas) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Ideas con lo que hay'),
        Text(
          'Platos simples que usan primero lo que está por vencer. Las '
          'porciones se ajustan a tu plan.',
          style: AppText.caption.copyWith(height: 1.4),
        ),
        const SizedBox(height: 10),
        for (final idea in ideas)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              blur: false,
              padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(idea.emoji, style: const TextStyle(fontSize: 22)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          idea.name,
                          style: AppText.headline.copyWith(fontSize: 15),
                        ),
                      ),
                      Icon(CupertinoIcons.time,
                          size: 14, color: AppColors.textTertiary),
                      const SizedBox(width: 3),
                      Text('${idea.minutes} min', style: AppText.caption),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(idea.why, style: AppText.footnote.copyWith(height: 1.35)),
                  const SizedBox(height: 6),
                  Text(
                    idea.ingredients.join(' · '),
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Aprox. ${idea.approxMacros.compactLabel}',
                    style: AppText.caption.copyWith(color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildWasteTips(List<String> tips) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('♻️', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Cero desperdicio',
                  style: AppText.headline.copyWith(fontSize: 15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final tip in tips)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•', style: AppText.body.copyWith(color: AppColors.primary)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      tip,
                      style: AppText.footnote.copyWith(height: 1.35),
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

// -----------------------------------------------------------------------------
// Piezas visuales
// -----------------------------------------------------------------------------

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.target, required this.onEdit});

  final NutritionTarget target;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.card),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF15803D), Color(0xFF22C55E)],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x3315803D),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  target.sourceLabel,
                  style: AppText.caption.copyWith(color: Colors.white70),
                ),
              ),
              Pressable(
                onTap: onEdit,
                pressedScale: 0.94,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(CupertinoIcons.flame, size: 13, color: Colors.white),
                      const SizedBox(width: 4),
                      Text(
                        target.hasGoal ? 'Mi plan' : 'Calculadora',
                        style: AppText.caption.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatThousands(target.kcal),
                style: AppText.largeTitle.copyWith(
                  fontSize: 38,
                  height: 1,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  'kcal',
                  style: AppText.headline.copyWith(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            target.goalLabel,
            style: AppText.footnote.copyWith(color: Colors.white.withValues(alpha: 0.9)),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _MacroChip(label: 'Proteína', value: '${target.protein} g'),
              _MacroChip(label: 'Carbos', value: '${target.carbs} g'),
              _MacroChip(label: 'Grasas', value: '${target.fat} g'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  const _MacroChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        '$label $value',
        style: AppText.caption.copyWith(color: Colors.white),
      ),
    );
  }
}

class _PantryRow extends StatelessWidget {
  const _PantryRow({required this.item, required this.today});

  final PantryItem item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final days = item.daysToExpire(today);
    final color = days == null
        ? AppColors.textTertiary
        : days <= 1
            ? AppColors.missing
            : days <= 3
                ? AppColors.low
                : AppColors.primary;
    final expiry = days == null
        ? null
        : days < 0
            ? 'Vencido'
            : days == 0
                ? 'Vence hoy'
                : days == 1
                    ? 'Vence mañana'
                    : 'Vence en $days días';

    return Row(
      children: [
        Text(item.category.emoji, style: const TextStyle(fontSize: 18)),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            item.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(item.quantityLabel, style: AppText.caption),
        if (expiry != null) ...[
          const SizedBox(width: 6),
          StatusPill(label: expiry, color: color),
        ],
      ],
    );
  }
}

class _ExpiringBanner extends StatelessWidget {
  const _ExpiringBanner({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.low.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.low.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(CupertinoIcons.time, size: 18, color: AppColors.low),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Empieza por ${names.take(3).join(', ')}: '
              '${names.length == 1 ? 'vence pronto' : 'vencen pronto'}.',
              style: AppText.footnote.copyWith(height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight, this.onTap});

  final PantryFoodInsight insight;
  final VoidCallback? onTap;

  Color get _accent => switch (insight.tier) {
        CoachTier.recommended => AppColors.primary,
        CoachTier.lessRecommended => AppColors.low,
        CoachTier.filtered => AppColors.missing,
        CoachTier.expired => AppColors.missing,
        CoachTier.noData => AppColors.textSecondary,
      };

  String get _tierLabel => switch (insight.tier) {
        CoachTier.recommended => 'Recomendado',
        CoachTier.lessRecommended => 'Con medida',
        CoachTier.filtered => 'Filtrado',
        CoachTier.expired => 'Vencido',
        CoachTier.noData => 'Sin datos',
      };

  @override
  Widget build(BuildContext context) {
    final days = insight.daysToExpire;
    final expiry = days == null
        ? null
        : days < 0
            ? 'Vencido'
            : days == 0
                ? 'Vence hoy'
                : days == 1
                    ? 'Vence mañana'
                    : days <= 3
                        ? 'Vence en $days días'
                        : null;

    return GlassCard(
      blur: false,
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  insight.food?.category.emoji ?? insight.item.category.emoji,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      insight.displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.headline.copyWith(fontSize: 15),
                    ),
                    if (insight.food != null) ...[
                      const SizedBox(height: 2),
                      Text(insight.per100Label, style: AppText.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              StatusPill(label: _tierLabel, color: _accent),
            ],
          ),
          if (insight.servingGrams > 0 &&
              insight.tier != CoachTier.filtered &&
              insight.tier != CoachTier.expired) ...[
            const SizedBox(height: 9),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(insight.portionLabel, style: AppText.caption),
                  const SizedBox(height: 2),
                  Text(insight.servingLabel, style: AppText.footnote),
                ],
              ),
            ),
          ],
          if (expiry != null) ...[
            const SizedBox(height: 8),
            StatusPill(
              label: expiry,
              color: days! <= 1 ? AppColors.missing : AppColors.low,
              icon: CupertinoIcons.time,
            ),
          ],
          const SizedBox(height: 9),
          for (final reason in insight.reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Container(
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: _accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      reason,
                      style: AppText.footnote.copyWith(height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
          if (insight.benefits != null && insight.benefits!.benefits.isNotEmpty) ...[
            const SizedBox(height: 2),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final benefit in insight.benefits!.benefits.take(3))
                  StatusPill(
                    label: '${benefit.emoji} ${benefit.title}',
                    color: AppColors.primary,
                  ),
              ],
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Ver ficha completa ›',
                style: AppText.caption.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.emoji,
    required this.text,
    this.title,
    this.color,
  });

  final String emoji;
  final String text;
  final String? title;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      blur: false,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: AppText.headline.copyWith(
                      fontSize: 14,
                      color: color ?? AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  text,
                  style: AppText.footnote.copyWith(height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
