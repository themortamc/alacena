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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, 4),
              sliver: SliverToBoxAdapter(
                child: Text('Agregar a tu despensa', style: AppText.title),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Toca lo que tienes en casa. Lo que ya está en tu despensa '
                  'aparece en gris.',
                  style: AppType.support,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              sliver: SliverToBoxAdapter(
                // Mismo campo de búsqueda en pastilla que "¿Qué quieres
                // cocinar?" en Inicio.
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    border: Border.all(color: AppColors.line),
                    boxShadow: AppCard.shadow,
                  ),
                  child: CupertinoSearchTextField(
                    placeholder: 'Buscar ingrediente',
                    onChanged: (v) => setState(() => _query = v),
                    backgroundColor: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.pill),
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 13, 12, 13),
                    prefixInsets: const EdgeInsetsDirectional.fromSTEB(
                      14,
                      0,
                      2,
                      2,
                    ),
                    prefixIcon: Icon(
                      CupertinoIcons.search,
                      color: AppColors.accent,
                    ),
                    itemSize: 19,
                    style: AppText.body.copyWith(fontSize: 14.5),
                    placeholderStyle: AppText.body.copyWith(
                      fontSize: 14.5,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ),
              ),
            ),
            if (byCategory.isEmpty)
              SliverPadding(
                padding: EdgeInsets.all(24),
                sliver: SliverToBoxAdapter(
                  child: Text('No está en el catálogo todavía.', style: AppText.footnote, textAlign: TextAlign.center),
                ),
              ),
            for (final entry in byCategory.entries)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Etiqueta de sección como "ÚSALOS PRIMERO" en Inicio:
                      // sin emoji, que ya lo lleva cada ingrediente.
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 4),
                        child: Text(
                          entry.key.label.toUpperCase(),
                          style: AppType.eyebrow.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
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
        // Degradado del color de la hoja detrás del botón, para que los chips
        // no se mezclen con él al hacer scroll.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: MediaQuery.paddingOf(context).bottom + 110,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: _selected.isEmpty ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.45],
                    colors: [
                      AppColors.background.withValues(alpha: 0),
                      AppColors.background,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 16,
          // Entra sin rebote; con "reducir movimiento" solo aparece/desaparece.
          child: AnimatedSlide(
            offset: _selected.isEmpty && !reduceMotion
                ? const Offset(0, 2)
                : Offset.zero,
            duration: const Duration(milliseconds: 300),
            curve: const Cubic(0.2, 0, 0, 1),
            child: AnimatedOpacity(
              opacity: _selected.isEmpty ? 0 : 1,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              // Mismo verde que los chips elegidos y que "Agregar" en Inicio.
              child: PillButton(
                label: _selected.length == 1
                    ? 'Agregar 1 insumo'
                    : 'Agregar ${_selected.length} insumos',
                icon: CupertinoIcons.plus,
                color: AppColors.buttonPrimary,
                elevated: true,
                expand: true,
                onPressed: _selected.isEmpty ? null : _add,
              ),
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
    // Tres estados sin puntos de color:
    // - elegido: verde lleno con check (igual que el botón "Agregar").
    // - ya en la despensa: gris suave, sin borde ni sombra.
    // - disponible: blanco con borde fino, como las tarjetas de Inicio.
    final Color fill;
    final Color edge;
    final Color textColor;
    if (selected) {
      fill = AppColors.buttonPrimary;
      edge = AppColors.buttonPrimary;
      textColor = Colors.white;
    } else if (inPantry) {
      fill = AppColors.surfaceMuted;
      edge = AppColors.surfaceMuted;
      textColor = AppColors.textSecondary;
    } else {
      fill = AppColors.surface;
      edge = AppColors.line;
      textColor = AppColors.textPrimary;
    }

    return Semantics(
      selected: selected,
      button: true,
      hint: inPantry && !selected ? 'Ya está en tu despensa' : null,
      child: Pressable(
        onTap: onTap,
        pressedScale: 0.96,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 14, 9),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(color: edge),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: inPantry && !selected ? 0.7 : 1,
                child: Text(
                  ingredient.emoji,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(width: 7),
              Text(
                ingredient.name,
                style: AppType.label.copyWith(
                  fontSize: 13.5,
                  color: textColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 5),
                const Icon(
                  CupertinoIcons.checkmark_alt,
                  size: 15,
                  color: Colors.white,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
