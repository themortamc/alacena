import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../models/models.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../pantry/pantry_screen.dart';
import '../scan_launcher.dart';
import 'pantry_visuals.dart';

/// Tarjeta principal del inicio: resumen de lo que hay en casa.
class PantrySummaryCard extends StatelessWidget {
  const PantrySummaryCard({super.key});

  void _openPantry(BuildContext context) => pushApple(
        context,
        title: 'Despensa',
        builder: (_) => const PantryScreen(),
      );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PantryCubit, PantryState>(
      builder: (context, state) {
        return GlassCard(
          strong: true,
          padding: const EdgeInsets.all(18),
          onTap: state.items.isEmpty ? null : () => _openPantry(context),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: switch (state.status) {
              PantryStatus.initial || PantryStatus.loading => const SizedBox(
                  height: 140,
                  child: Center(child: CupertinoActivityIndicator()),
                ),
              PantryStatus.failure => _Failure(onRetry: context.read<PantryCubit>().load),
              PantryStatus.ready when state.items.isEmpty => const _Empty(),
              PantryStatus.ready => _Summary(
                  state: state,
                  today: context.read<PantryCubit>().today,
                  onOpen: () => _openPantry(context),
                ),
            },
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text('🧺', style: TextStyle(fontSize: 18)),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Text('Tu despensa', style: AppText.headline)),
        ?trailing,
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.state, required this.today, required this.onOpen});

  final PantryState state;
  final DateTime today;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final warningDays = context.select((ProfileCubit c) => c.state.settings.expiryWarningDays);
    final soon = state.expiringSoon(today, withinDays: warningDays);
    final expired = state.expired(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Header(
          trailing: Icon(CupertinoIcons.chevron_right, size: 18, color: AppColors.textTertiary),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TweenAnimationBuilder<int>(
              tween: IntTween(begin: 0, end: state.items.length),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => Text('$v', style: AppText.largeTitle.copyWith(fontSize: 40, height: 1)),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                'insumos en ${state.presentCategories.length} categorías',
                style: AppText.footnote,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Stat(
                label: 'Vencen pronto',
                value: soon.length,
                color: AppColors.low,
                icon: CupertinoIcons.clock_fill,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat(
                label: 'Vencidos',
                value: expired.length,
                color: AppColors.missing,
                icon: CupertinoIcons.exclamationmark_triangle_fill,
              ),
            ),
          ],
        ),
        if (soon.isNotEmpty) ...[
          const SizedBox(height: 14),
          const Text('Úsalos primero', style: AppText.caption),
          const SizedBox(height: 8),
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: soon.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) => _ExpiringChip(item: soon[i], today: today),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: PillButton(
                label: 'Agregar',
                icon: CupertinoIcons.plus,
                expand: true,
                onPressed: () => showScanActions(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PillButton(
                label: 'Ver despensa',
                primary: false,
                expand: true,
                onPressed: onOpen,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color, required this.icon});

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final active = value > 0;
    final c = active ? color : AppColors.textTertiary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: c),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: AppText.footnote.copyWith(color: AppColors.textPrimary))),
          Text('$value', style: AppText.headline.copyWith(color: c)),
        ],
      ),
    );
  }
}

class _ExpiringChip extends StatelessWidget {
  const _ExpiringChip({required this.item, required this.today});

  final PantryItem item;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.low.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${PantryVisuals.emojiFor(item)} ${item.displayName} · ${PantryVisuals.expiryShort(item, today)}',
        style: AppText.footnote.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final launcher = context.read<ScanLauncher>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Header(),
        const SizedBox(height: 14),
        const Text('Tu despensa está vacía', style: AppText.title),
        const SizedBox(height: 4),
        const Text(
          'Carga lo que tienes en casa y te diré qué puedes cocinar.',
          style: AppText.footnote,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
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
        ),
      ],
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Header(),
        const SizedBox(height: 14),
        const Text('No pudimos leer tu despensa', style: AppText.headline),
        const SizedBox(height: 12),
        PillButton(label: 'Reintentar', icon: CupertinoIcons.refresh, onPressed: onRetry),
      ],
    );
  }
}
