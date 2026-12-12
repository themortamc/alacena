import 'dart:math' as math;

import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_view.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Color asociado a cada ánimo (barra de vitalidad).
Color petMoodColor(PetMood mood) {
  switch (mood) {
    case PetMood.marchito:
      return const Color(0xFF9A8F7A);
    case PetMood.decaido:
      return const Color(0xFFE0A030);
    case PetMood.normal:
      return const Color(0xFF8BC34A);
    case PetMood.feliz:
      return const Color(0xFF43A047);
    case PetMood.radiante:
      return const Color(0xFF00B386);
  }
}

/// Etiqueta amable del ánimo (sin tono de reproche).
String petMoodLabel(PetMood mood) {
  switch (mood) {
    case PetMood.marchito:
      return 'Descansando';
    case PetMood.decaido:
      return 'Cansado';
    case PetMood.normal:
      return 'Tranquilo';
    case PetMood.feliz:
      return 'Feliz';
    case PetMood.radiante:
      return 'Radiante';
  }
}

/// Diálogo para renombrar a la mascota (máx. 16 caracteres).
/// Devuelve el nombre nuevo o null si se cancela. Pensado para que quien
/// recibe `onRename` lo llame y luego use `controller.rename(...)`.
Future<String?> showPetRenameDialog(BuildContext context, String currentName) {
  return showDialog<String>(
    context: context,
    builder: (_) => _RenameDialog(initial: currentName),
  );
}

class PetHeroCard extends StatelessWidget {
  const PetHeroCard({
    super.key,
    required this.name,
    required this.vitality,
    required this.mood,
    required this.message,
    required this.streak,
    required this.equipped,
    required this.onOpenWardrobe,
    required this.onRename,
    this.animate = true,
    this.celebrateTick = 0,
  });

  final String name;
  final int vitality;
  final PetMood mood;
  final String message;
  final int streak;
  final Map<AccessorySlot, String> equipped;
  final VoidCallback onOpenWardrobe;
  final VoidCallback onRename;
  final bool animate;
  final int celebrateTick;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final moodColor = petMoodColor(mood);
    final level = vitality.clamp(0, 100).toInt();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, cons) {
          final petSize = cons.maxWidth.isFinite
              ? math.min(240.0, cons.maxWidth).toDouble()
              : 220.0;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: PetView(
                  vitality: vitality,
                  equipped: equipped,
                  size: petSize,
                  animate: animate,
                  celebrateTick: celebrateTick,
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Semantics(
                  button: true,
                  label: 'Cambiar el nombre de $name',
                  child: ExcludeSemantics(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: onRename,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.edit_rounded,
                                size: 16,
                                color: scheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text('Vitalidad', style: theme.textTheme.labelMedium),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '${petMoodLabel(mood)} · $level',
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Semantics(
                label: 'Vitalidad',
                value: '$level de 100',
                child: ExcludeSemantics(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: level / 100),
                      duration: animate
                          ? const Duration(milliseconds: 600)
                          : Duration.zero,
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) {
                        return Container(
                          height: 12,
                          color: AppColors.border,
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: v.clamp(0.0, 1.0).toDouble(),
                            child: Container(color: moodColor),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  _StreakChip(streak: streak),
                  FilledButton.tonalIcon(
                    onPressed: onOpenWardrobe,
                    icon: const Icon(Icons.checkroom_rounded),
                    label: const Text('Armario'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = 'Racha $streak ${streak == 1 ? 'día' : 'días'}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 18,
            color: streak > 0
                ? const Color(0xFFF57C00)
                : scheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  static const int _maxLen = 16;
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial.length > _maxLen
        ? widget.initial.substring(0, _maxLen)
        : widget.initial;
    _ctrl = TextEditingController(text: initial);
    _ctrl.selection = TextSelection(baseOffset: 0, extentOffset: initial.length);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _ctrl.text.trim();
    if (value.isEmpty) return;
    Navigator.of(context).pop(
      value.length > _maxLen ? value.substring(0, _maxLen) : value,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Ponle nombre'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: _maxLen,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        decoration: const InputDecoration(labelText: 'Nombre'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _ctrl,
          builder: (context, value, _) {
            return FilledButton(
              onPressed: value.text.trim().isEmpty ? null : _submit,
              child: const Text('Guardar'),
            );
          },
        ),
      ],
    );
  }
}
