import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../scan_launcher.dart';
import '../widgets/pantry_visuals.dart';

/// Inventario completo: búsqueda, filtro por categoría, cantidades y
/// vencimientos.
class PantryScreen extends StatelessWidget {
  const PantryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PantryCubit, PantryState>(
      listenWhen: (a, b) => b.message != null && a.message != b.message,
      listener: (context, state) => showToast(
        context,
        state.message!,
        icon: CupertinoIcons.exclamationmark_circle_fill,
      ),
      builder: (context, state) {
        final cubit = context.read<PantryCubit>();
        final today = cubit.today;
        final expired = state.expired(today);
        final grouped = state.grouped;

        return AppleScaffold(
          title: 'Despensa',
          trailing: NavBarAction(
            icon: CupertinoIcons.plus_circle_fill,
            semanticLabel: 'Agregar insumos',
            onPressed: () => showScanActions(context),
          ),
          slivers: [
            if (state.items.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                sliver: SliverToBoxAdapter(
                  child: CupertinoSearchTextField(
                    placeholder: 'Buscar en tu despensa',
                    onChanged: cubit.search,
                    backgroundColor: AppColors.surface.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _CategoryFilter(
                  categories: state.presentCategories,
                  selected: state.selectedCategory,
                  onSelected: cubit.selectCategory,
                ),
              ),
            ],
            if (expired.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _ExpiredBanner(
                    count: expired.length,
                    onClear: () async {
                      final n = await cubit.removeExpired();
                      if (context.mounted) {
                        showToast(context, '$n ${n == 1 ? 'vencido quitado' : 'vencidos quitados'}');
                      }
                    },
                  ),
                ),
              ),
            if (state.status != PantryStatus.ready)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CupertinoActivityIndicator(),
                ),
              )
            else if (state.items.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(child: _EmptyPantry()),
              )
            else if (grouped.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    emoji: '🔍',
                    title: 'Nada coincide',
                    message: 'Prueba con otro nombre o quita el filtro.',
                  ),
                ),
              )
            else
              for (final entry in grouped.entries)
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(title: '${entry.key.emoji} ${entry.key.label}'),
                        GlassCard(
                          blur: false,
                          strong: true,
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < entry.value.length; i++) ...[
                                if (i > 0) const _Separator(),
                                _PantryTile(item: entry.value[i], today: today),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class _Separator extends StatelessWidget {
  const _Separator();

  @override
  Widget build(BuildContext context) =>
      Padding(padding: EdgeInsets.only(left: 64), child: Divider(height: 0.5, thickness: 0.5, color: AppColors.border));
}

class _PantryTile extends StatelessWidget {
  const _PantryTile({required this.item, required this.today});

  final PantryItem item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PantryCubit>();
    final warningDays = context.select((ProfileCubit c) => c.state.settings.expiryWarningDays);
    final badge = PantryVisuals.expiryBadge(item, today, warningDays: warningDays);
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.missing,
        child: const Icon(CupertinoIcons.trash_fill, color: Colors.white),
      ),
      onDismissed: (_) async {
        await cubit.remove(item.id);
        if (context.mounted) showToast(context, '${item.displayName} eliminado', icon: CupertinoIcons.trash);
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(PantryVisuals.emojiFor(item), style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.displayName, style: AppText.body.copyWith(fontWeight: FontWeight.w600)),
                  if (badge != null) ...[
                    const SizedBox(height: 4),
                    StatusPill(label: badge.$1, color: badge.$2),
                  ],
                ],
              ),
            ),
            QuantityStepper(
              label: item.quantityLabel,
              onDecrement: () async {
                final removed = await cubit.changeQuantity(item.id, -1);
                if (removed != null && context.mounted) {
                  showToast(context, 'Se acabó: ${removed.displayName}', icon: CupertinoIcons.cart_badge_minus);
                }
              },
              onIncrement: () => cubit.changeQuantity(item.id, 1),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.categories, required this.selected, required this.onSelected});

  final List<PantryCategory> categories;
  final PantryCategory? selected;
  final ValueChanged<PantryCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _FilterChip(label: 'Todas', selected: selected == null, onTap: () => onSelected(null)),
          for (final c in categories)
            _FilterChip(
              label: '${c.emoji} ${c.label}',
              selected: selected == c,
              onTap: () => onSelected(selected == c ? null : c),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? AppColors.textPrimary : AppColors.surface.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: selected ? AppColors.textPrimary : AppColors.border),
          ),
          child: Text(
            label,
            style: AppText.footnote.copyWith(
              color: selected ? Colors.white : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpiredBanner extends StatelessWidget {
  const _ExpiredBanner({required this.count, required this.onClear});

  final int count;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      tint: AppColors.dark ? const Color(0x33E11D48) : const Color(0xCCFFF1F2),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(CupertinoIcons.exclamationmark_triangle_fill, color: AppColors.missing, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              count == 1 ? 'Tienes 1 insumo vencido' : 'Tienes $count insumos vencidos',
              style: AppText.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          PillButton(label: 'Quitar', color: AppColors.missing, primary: false, onPressed: onClear),
        ],
      ),
    );
  }
}

class _EmptyPantry extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final launcher = context.read<ScanLauncher>();
    return EmptyState(
      emoji: '🧺',
      title: 'Tu despensa está vacía',
      message: 'Carga lo que tienes en casa para saber qué puedes cocinar.',
      actions: [
        PillButton(
          label: 'Escanear alacena',
          icon: CupertinoIcons.camera_fill,
          onPressed: () => launcher.launch(context, ScanKind.pantryPhoto),
        ),
        PillButton(
          label: 'Escanear ticket',
          icon: CupertinoIcons.doc_text_fill,
          primary: false,
          onPressed: () => launcher.launch(context, ScanKind.receiptPhoto),
        ),
        PillButton(
          label: 'Elegir del catálogo',
          icon: CupertinoIcons.square_grid_2x2_fill,
          primary: false,
          onPressed: () => launcher.launch(context, ScanKind.catalog),
        ),
      ],
    );
  }
}
