import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/shopping_list_cubit.dart';
import '../widgets/pantry_visuals.dart';

/// Lista de compras: marcar comprados y pasarlos a la despensa.
class ShoppingListScreen extends StatelessWidget {
  const ShoppingListScreen({super.key});

  Future<void> _moveToPantry(BuildContext context) async {
    final items = await context.read<ShoppingListCubit>().takeBought();
    if (!context.mounted || items.isEmpty) return;
    await context.read<PantryCubit>().addItems(items);
    if (context.mounted) {
      showToast(
        context,
        items.length == 1 ? '1 insumo pasó a tu despensa' : '${items.length} insumos pasaron a tu despensa',
        icon: CupertinoIcons.archivebox_fill,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ShoppingListCubit, ShoppingListState>(
      builder: (context, state) {
        final bought = state.bought;
        return AppleScaffold(
          title: 'Lista de compras',
          slivers: [
            if (state.items.isEmpty)
              const SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: EmptyState(
                    emoji: '🛒',
                    title: 'Tu lista está vacía',
                    message: 'Busca un plato en Inicio y agrega lo que te falta.',
                  ),
                ),
              ),
            for (final entry in state.groupedPending.entries)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _Group(title: '${entry.key.emoji} ${entry.key.label}', items: entry.value),
                ),
              ),
            if (bought.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _Group(title: 'Comprados (${bought.length})', items: bought),
                      const SizedBox(height: 14),
                      PillButton(
                        label: bought.length == 1 ? 'Pasar 1 a la despensa' : 'Pasar ${bought.length} a la despensa',
                        icon: CupertinoIcons.archivebox_fill,
                        expand: true,
                        onPressed: () => _moveToPantry(context),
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

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.items});

  final String title;
  final List<ShoppingListItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: title),
        GlassCard(
          blur: false,
          strong: true,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: 52),
                    child: Divider(height: 0.5, thickness: 0.5, color: AppColors.border),
                  ),
                _ShoppingTile(item: items[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ShoppingTile extends StatelessWidget {
  const _ShoppingTile({required this.item});

  final ShoppingListItem item;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<ShoppingListCubit>();
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: AppColors.missing,
        child: const Icon(CupertinoIcons.trash_fill, color: Colors.white),
      ),
      onDismissed: (_) => cubit.remove(item.id),
      child: Pressable(
        pressedScale: 0.99,
        onTap: () => cubit.toggle(item.id),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          child: Row(
            children: [
              _CheckCircle(checked: item.bought),
              const SizedBox(width: 12),
              Text(PantryVisuals.emojiForName(item.name), style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: AppText.body.copyWith(
                        fontWeight: FontWeight.w600,
                        color: item.bought ? AppColors.textTertiary : AppColors.textPrimary,
                        decoration: item.bought ? TextDecoration.lineThrough : TextDecoration.none,
                      ),
                      child: Text(item.name),
                    ),
                    if (item.forDish != null)
                      Text('Para: ${item.forDish}', style: AppText.footnote.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              Text(item.quantityLabel, style: AppText.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.checked});

  final bool checked;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutBack,
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: checked ? AppColors.primary : Colors.transparent,
        border: Border.all(color: checked ? AppColors.primary : AppColors.textTertiary, width: 1.6),
      ),
      child: AnimatedScale(
        scale: checked ? 1 : 0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutBack,
        child: const Icon(CupertinoIcons.checkmark_alt, size: 16, color: Colors.white),
      ),
    );
  }
}
