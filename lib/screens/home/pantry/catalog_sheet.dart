import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/pantry_cubit.dart';

/// Abre el catálogo de chips tocables para agregar insumos rápido.
Future<void> showCatalogSheet(BuildContext context) {
  return showAppleSheet<void>(
    context: context,
    builder: (context, controller) => _CatalogSheet(controller: controller),
  );
}

class _CatalogSheet extends StatefulWidget {
  const _CatalogSheet({required this.controller});

  final ScrollController controller;

  @override
  State<_CatalogSheet> createState() => _CatalogSheetState();
}

class _CatalogSheetState extends State<_CatalogSheet> {
  final Set<String> _selected = {};
  String _query = '';

  List<CatalogIngredient> get _picks =>
      Mocks.ingredientCatalog.where((c) => _selected.contains(c.name)).toList();

  Future<void> _add() async {
    final picks = _picks;
    if (picks.isEmpty) return;
    final n = await context.read<PantryCubit>().addFromCatalog(picks);
    if (!mounted) return;
    showToast(context, n == 1 ? '1 insumo agregado' : '$n insumos agregados');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pantry = context.watch<PantryCubit>();
    final q = IngredientName.normalize(_query);
    final byCategory = <PantryCategory, List<CatalogIngredient>>{};
    for (final c in Mocks.ingredientCatalog) {
      if (q.isNotEmpty && !IngredientName.normalize(c.name).contains(q)) continue;
      byCategory.putIfAbsent(c.category, () => []).add(c);
    }

    return Stack(
      children: [
        CustomScrollView(
          controller: widget.controller,
          physics: const BouncingScrollPhysics(),
          slivers: [
            const SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, 4),
              sliver: SliverToBoxAdapter(
                child: Text('Agregar a tu despensa', style: AppText.title),
              ),
            ),
            const SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Text('Toca lo que tienes en casa.', style: AppText.footnote),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              sliver: SliverToBoxAdapter(
                child: CupertinoSearchTextField(
                  placeholder: 'Buscar ingrediente',
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
            ),
            if (byCategory.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.all(24),
                sliver: SliverToBoxAdapter(
                  child: Text('No está en el catálogo todavía.', style: AppText.footnote, textAlign: TextAlign.center),
                ),
              ),
            for (final entry in byCategory.entries)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${entry.key.emoji} ${entry.key.label}', style: AppText.caption),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in entry.value)
                            _IngredientChip(
                              ingredient: c,
                              selected: _selected.contains(c.name),
                              inPantry: pantry.contains(c.name),
                              onTap: () => setState(() {
                                if (!_selected.remove(c.name)) _selected.add(c.name);
                              }),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 16,
          child: AnimatedSlide(
            offset: _selected.isEmpty ? const Offset(0, 2) : Offset.zero,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            child: PillButton(
              label: _selected.length == 1 ? 'Agregar 1 insumo' : 'Agregar ${_selected.length} insumos',
              icon: CupertinoIcons.plus,
              expand: true,
              onPressed: _selected.isEmpty ? null : _add,
            ),
          ),
        ),
      ],
    );
  }
}

class _IngredientChip extends StatelessWidget {
  const _IngredientChip({
    required this.ingredient,
    required this.selected,
    required this.inPantry,
    required this.onTap,
  });

  final CatalogIngredient ingredient;
  final bool selected;
  final bool inPantry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.93,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.white,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: selected ? AppColors.primary : AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(ingredient.emoji, style: const TextStyle(fontSize: 15)),
              const SizedBox(width: 6),
              Text(
                ingredient.name,
                style: AppText.footnote.copyWith(
                  color: selected ? Colors.white : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 4),
                const Icon(CupertinoIcons.checkmark_alt, size: 14, color: Colors.white),
              ] else if (inPantry) ...[
                const SizedBox(width: 6),
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(color: AppColors.have, shape: BoxShape.circle),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
