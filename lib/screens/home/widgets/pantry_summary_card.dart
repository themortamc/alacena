import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
        return AppCard(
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
              PantryStatus.failure => _Failure(
                onRetry: context.read<PantryCubit>().load,
              ),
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
  const _Header();

  @override
  Widget build(BuildContext context) =>
      Text('TU DESPENSA', style: AppType.eyebrow);
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.state,
    required this.today,
    required this.onOpen,
  });

  final PantryState state;
  final DateTime today;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final warningDays = context.select(
      (ProfileCubit c) => c.state.settings.expiryWarningDays,
    );
    final soon = state.expiringSoon(today, withinDays: warningDays);
    final expired = state.expired(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Header(),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      TweenAnimationBuilder<int>(
                        tween: IntTween(begin: 0, end: state.items.length),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOutCubic,
                        builder: (_, v, _) =>
                            Text('$v', style: AppType.bigNumber),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'insumos en ${state.presentCategories.length} categorías',
                          style: AppType.support,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconCircleButton(
              icon: CupertinoIcons.chevron_right,
              iconSize: 17,
              semanticLabel: 'Abrir despensa',
              onPressed: onOpen,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _Stat(
                label: 'Vencen pronto',
                value: soon.length,
                tone: _StatTone.warn,
                icon: CupertinoIcons.clock,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Stat(
                label: 'Vencidos',
                value: expired.length,
                tone: _StatTone.danger,
                icon: CupertinoIcons.exclamationmark_triangle,
              ),
            ),
          ],
        ),
        if (soon.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'ÚSALOS PRIMERO',
            style: AppType.eyebrow.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: soon.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => _ExpiringChip(item: soon[i], today: today),
            ),
          ),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: PillButton(
                label: 'Agregar',
                icon: CupertinoIcons.plus,
                color: AppColors.buttonPrimary,
                elevated: true,
                expand: true,
                onPressed: () => showScanActions(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: PillButton(
                label: 'Ver despensa',
                primary: false,
                tonal: true,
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

enum _StatTone { warn, danger }

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.tone,
    required this.icon,
  });

  final String label;
  final int value;
  final _StatTone tone;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final active = value > 0;
    final (Color fg, Color bg, Color border) = !active
        ? (AppColors.textTertiary, AppColors.surfaceMuted, AppColors.line)
        : switch (tone) {
            _StatTone.warn => (
              AppColors.warn,
              AppColors.warnSoft,
              AppColors.warnBorder,
            ),
            _StatTone.danger => (
              AppColors.missing,
              AppColors.missing.withValues(alpha: 0.12),
              AppColors.missing.withValues(alpha: 0.35),
            ),
          };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(icon, size: 17, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.footnote.copyWith(
                color: active ? AppColors.textPrimary : AppColors.textSecondary,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$value',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: fg,
              fontFeatures: AppType.tabular,
            ),
          ),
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
      padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.warnSoft,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: AppColors.warnBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(CupertinoIcons.clock, size: 14, color: AppColors.warn),
          const SizedBox(width: 6),
          Text(item.displayName, style: AppType.label.copyWith(fontSize: 13.5)),
          const SizedBox(width: 6),
          Text(
            PantryVisuals.expiryShort(item, today),
            style: AppType.label.copyWith(
              fontSize: 13.5,
              // Días restantes: naranja en claro, ámbar en oscuro (es un aviso).
              color: AppColors.dark ? AppColors.warn : AppColors.accent,
              fontFeatures: AppType.tabular,
            ),
          ),
        ],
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
        Text('Tu despensa está vacía', style: AppText.title),
        const SizedBox(height: 4),
        Text(
          'Carga lo que tienes en casa y te diré qué puedes cocinar.',
          style: AppType.support,
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PillButton(
              label: 'Escanear alacena',
              icon: CupertinoIcons.camera_fill,
              color: AppColors.buttonPrimary,
              elevated: true,
              onPressed: () => launcher.launch(context, ScanKind.pantryPhoto),
            ),
            PillButton(
              label: 'Escanear ticket',
              icon: CupertinoIcons.doc_text_fill,
              primary: false,
              tonal: true,
              onPressed: () => launcher.launch(context, ScanKind.receiptPhoto),
            ),
            PillButton(
              label: 'Elegir del catálogo',
              icon: CupertinoIcons.square_grid_2x2_fill,
              primary: false,
              tonal: true,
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
        Text('No pudimos leer tu despensa', style: AppText.headline),
        const SizedBox(height: 12),
        PillButton(
          label: 'Reintentar',
          icon: CupertinoIcons.refresh,
          onPressed: onRetry,
        ),
      ],
    );
  }
}
