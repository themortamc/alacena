import 'dart:async';

import 'package:alacena/screens/tips/pet/pet_controller.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/widgets/accessory_thumb.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_view.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

String petSlotLabel(AccessorySlot slot) {
  switch (slot) {
    case AccessorySlot.head:
      return 'Cabeza';
    case AccessorySlot.face:
      return 'Cara';
    case AccessorySlot.neck:
      return 'Cuello';
    case AccessorySlot.background:
      return 'Fondo';
  }
}

/// Bottom sheet del armario. Se abre por el Navigator raíz (fuera del
/// provider), por eso recibe el controller y escucha con ListenableBuilder.
Future<void> showWardrobe(BuildContext context, PetController controller) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _WardrobeSheet(controller: controller),
  );
}

class _WardrobeSheet extends StatefulWidget {
  const _WardrobeSheet({required this.controller});

  final PetController controller;

  @override
  State<_WardrobeSheet> createState() => _WardrobeSheetState();
}

class _WardrobeSheetState extends State<_WardrobeSheet> {
  AccessorySlot _slot = AccessorySlot.head;

  void _toggle(Accessory a, bool isEquipped) {
    final c = widget.controller;
    if (isEquipped) {
      unawaited(c.unequip(a.slot));
    } else {
      unawaited(c.equip(a.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final c = widget.controller;
        final equipped = c.state.equipped;
        final items = c.catalog.where((a) => a.slot == _slot).toList();
        final unlockedCount = items.where((a) => c.isUnlocked(a.id)).length;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: PetView(
                  vitality: c.vitality,
                  equipped: equipped,
                  size: 160,
                ),
              ),
              Text(
                'Armario de ${c.state.name}',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final s in AccessorySlot.values)
                    ChoiceChip(
                      label: Text(petSlotLabel(s)),
                      selected: s == _slot,
                      onSelected: (_) => setState(() => _slot = s),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '$unlockedCount de ${items.length} desbloqueados',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, cons) {
                  const gap = 10.0;
                  final w = (cons.maxWidth - 2 * gap) / 3;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final a in items)
                        SizedBox(
                          width: w,
                          child: _AccessoryCell(
                            accessory: a,
                            unlocked: c.isUnlocked(a.id),
                            equipped: c.equippedIn(a.slot) == a.id,
                            onTap: c.isUnlocked(a.id)
                                ? () => _toggle(a, c.equippedIn(a.slot) == a.id)
                                : null,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AccessoryCell extends StatelessWidget {
  const _AccessoryCell({
    required this.accessory,
    required this.unlocked,
    required this.equipped,
    required this.onTap,
  });

  final Accessory accessory;
  final bool unlocked;
  final bool equipped;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final label = unlocked
        ? '${accessory.name}${equipped ? ', equipado' : ''}'
        : '${accessory.name}, bloqueado. ${accessory.unlockHint}';

    return Semantics(
      button: unlocked,
      enabled: unlocked,
      selected: equipped,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: scheme.surface,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: equipped ? AppColors.primary : AppColors.border,
              width: equipped ? 2 : 1,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 64,
                    height: 56,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Opacity(
                          opacity: unlocked ? 1 : 0.40,
                          child: AccessoryThumb(
                            accessoryId: accessory.id,
                            size: 56,
                          ),
                        ),
                        if (!unlocked)
                          Icon(
                            Icons.lock_rounded,
                            size: 22,
                            color: scheme.onSurfaceVariant,
                          ),
                        if (equipped)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.check_rounded,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    accessory.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  if (!unlocked) ...[
                    const SizedBox(height: 2),
                    Text(
                      accessory.unlockHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
