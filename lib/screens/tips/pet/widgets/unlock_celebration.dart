import 'package:alacena/screens/tips/pet/pet_controller.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/widgets/accessory_thumb.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_view.dart';
import 'package:alacena/screens/tips/pet/widgets/wardrobe_sheet.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Diálogo «¡Nuevo accesorio!». Varios desbloqueos juntos = una sola
/// celebración. Recibe el controller por parámetro (el diálogo vive fuera
/// del provider).
Future<void> showUnlockCelebration(
  BuildContext context,
  PetController controller,
  List<Accessory> unlocked,
) {
  if (unlocked.isEmpty) return Future<void>.value();
  return showDialog<void>(
    context: context,
    builder: (_) => _UnlockDialog(
      controller: controller,
      unlocked: List<Accessory>.of(unlocked),
    ),
  );
}

class _UnlockDialog extends StatefulWidget {
  const _UnlockDialog({required this.controller, required this.unlocked});

  final PetController controller;
  final List<Accessory> unlocked;

  @override
  State<_UnlockDialog> createState() => _UnlockDialogState();
}

class _UnlockDialogState extends State<_UnlockDialog> {
  int _tick = 0;

  @override
  void initState() {
    super.initState();
    // Dispara la animación de celebración de la mascota tras el primer frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _tick = 1);
    });
  }

  Future<void> _equipAll() async {
    for (final a in widget.unlocked) {
      await widget.controller.equip(a.id);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final many = widget.unlocked.length > 1;

    return AlertDialog(
      scrollable: true,
      title: Text(
        many ? '¡Nuevos accesorios!' : '¡Nuevo accesorio!',
        textAlign: TextAlign.center,
      ),
      content: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final preview =
              Map<AccessorySlot, String>.of(widget.controller.state.equipped);
          for (final a in widget.unlocked) {
            preview[a.slot] = a.id;
          }
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: PetView(
                  vitality: widget.controller.vitality,
                  equipped: preview,
                  size: 180,
                  celebrateTick: _tick,
                ),
              ),
              const SizedBox(height: 12),
              for (final a in widget.unlocked)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        AccessoryThumb(accessoryId: a.id, size: 48),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                a.name,
                                style: theme.textTheme.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                petSlotLabel(a.slot),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Luego'),
        ),
        FilledButton(
          onPressed: _equipAll,
          child: const Text('Equipar'),
        ),
      ],
    );
  }
}
