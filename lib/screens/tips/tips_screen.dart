import 'dart:async';

import 'package:alacena/screens/tips/pet/pet_controller.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_hero_card.dart';
import 'package:alacena/screens/tips/pet/widgets/unlock_celebration.dart';
import 'package:alacena/screens/tips/pet/widgets/wardrobe_sheet.dart';
import 'package:alacena/screens/tips/tips_controller.dart';
import 'package:alacena/screens/tips/widgets/challenge_card.dart';
import 'package:alacena/screens/tips/widgets/rings_summary_card.dart';
import 'package:alacena/screens/tips/widgets/tip_tile.dart';
import 'package:alacena/screens/tips/widgets/tips_empty_state.dart';
import 'package:alacena/screens/tips/widgets/tips_section_header.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:alacena/widgets/responsive_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TipsScreen extends StatefulWidget {
  const TipsScreen({
    super.key,
    this.result,
    this.animatePet = true,
    this.petController,
  });

  final AlacenaAnalysisResult? result;
  final bool animatePet;
  /// Solo para previews y pruebas. La app real crea su propio controlador.
  final PetController? petController;

  @override
  State<TipsScreen> createState() => _TipsScreenState();
}

class _TipsScreenState extends State<TipsScreen> {
  final GlobalKey<_TipsBodyState> _bodyKey = GlobalKey<_TipsBodyState>();

  @override
  void initState() {
    super.initState();
    _scheduleResultUpdate(widget.result);
  }

  @override
  void didUpdateWidget(covariant TipsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.result, widget.result)) {
      _scheduleResultUpdate(widget.result);
    }
  }

  void _scheduleResultUpdate(AlacenaAnalysisResult? result) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _bodyKey.currentState?.updateResult(result);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveShell(
      child: MultiProvider(
        providers: [
          if (widget.petController == null)
            ChangeNotifierProvider<PetController>(
              create: (_) => PetController()..load(),
            )
          else
            ChangeNotifierProvider<PetController>.value(
              value: widget.petController!,
            ),
          ChangeNotifierProvider<TipsController>(
            create: (context) => TipsController(
              onCare: (event) {
                unawaited(context.read<PetController>().record(event));
              },
            )..load(),
          ),
        ],
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: _TipsBody(
              key: _bodyKey,
              animatePet: widget.animatePet,
            ),
          ),
        ),
      ),
    );
  }
}

class _TipsBody extends StatefulWidget {
  const _TipsBody({super.key, required this.animatePet});

  final bool animatePet;

  @override
  State<_TipsBody> createState() => _TipsBodyState();
}

class _TipsBodyState extends State<_TipsBody> with WidgetsBindingObserver {
  PetController? _petController;
  bool _celebrationScheduled = false;
  bool _showingCelebration = false;
  int _celebrateTick = 0;

  void updateResult(AlacenaAnalysisResult? result) =>
      context.read<TipsController>().updateResult(result);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = context.read<PetController>();
    if (identical(next, _petController)) return;
    _petController?.removeListener(_onPetChanged);
    _petController = next;
    next.addListener(_onPetChanged);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _petController?.refresh();
    }
  }

  void _onPetChanged() {
    if (!mounted || _celebrationScheduled || _showingCelebration) return;
    _celebrationScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _celebrationScheduled = false;
      if (!mounted) return;
      final controller = _petController;
      if (controller == null) return;
      final unlocked = controller.takePendingUnlocks();
      if (unlocked.isEmpty) return;
      setState(() {
        _celebrateTick++;
        _showingCelebration = true;
      });
      unawaited(
        showUnlockCelebration(context, controller, unlocked).whenComplete(() {
          _showingCelebration = false;
          if (mounted) _onPetChanged();
        }),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _petController?.removeListener(_onPetChanged);
    super.dispose();
  }

  Future<void> _renamePet(PetController controller) async {
    final textController = TextEditingController(text: controller.state.name);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Cambiar nombre', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 16,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Nombre de tu mascota'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(textController.text),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    textController.dispose();
    if (name != null) await controller.rename(name);
  }

  @override
  Widget build(BuildContext context) => Consumer2<TipsController, PetController>(
        builder: (context, tips, pet, _) {
          if (tips.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final summary = tips.summary;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 104),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cero desperdicio',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                if (summary != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    summary.headline,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
                const SizedBox(height: 18),
                PetHeroCard(
                  name: pet.state.name,
                  vitality: pet.vitality,
                  mood: pet.mood,
                  message: pet.message,
                  streak: pet.streak,
                  equipped: pet.state.equipped,
                  animate: widget.animatePet,
                  celebrateTick: _celebrateTick,
                  onOpenWardrobe: () => showWardrobe(context, pet),
                  onRename: () => _renamePet(pet),
                ),
                const SizedBox(height: 22),
                if (summary != null) ...[
                  RingsSummaryCard(summary: summary),
                  const SizedBox(height: 24),
                  TipsSectionHeader(
                    title: 'Tips para hoy',
                    trailing: '${tips.doneTipsCount} de ${summary.tips.length} hechos',
                  ),
                  const SizedBox(height: 12),
                  for (final tip in summary.tips) ...[
                    TipTile(
                      tip: tip,
                      onToggle: () => tips.toggleTip(tip.id),
                    ),
                    const SizedBox(height: 10),
                  ],
                ] else ...[
                  TipsEmptyState(
                    onLoadDemo: () => tips.updateResult(
                      AlacenaAnalysisResult.mock(mode: ScanMode.pantry),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
                const TipsSectionHeader(title: 'Retos'),
                const SizedBox(height: 12),
                for (final challenge in tips.challenges) ...[
                  ChallengeCard(
                    challenge: challenge,
                    onMarkToday: () => tips.markChallengeToday(challenge.id),
                    onReset: () => tips.resetChallenge(challenge.id),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      );
}
