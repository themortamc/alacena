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
  const TipsScreen({super.key, this.result});

  final AlacenaAnalysisResult? result;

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
      child: ChangeNotifierProvider<TipsController>(
        create: (_) => TipsController()..load(),
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            bottom: false,
            child: _TipsBody(key: _bodyKey),
          ),
        ),
      ),
    );
  }
}

class _TipsBody extends StatefulWidget {
  const _TipsBody({super.key});

  @override
  State<_TipsBody> createState() => _TipsBodyState();
}

class _TipsBodyState extends State<_TipsBody> {
  void updateResult(AlacenaAnalysisResult? result) =>
      context.read<TipsController>().updateResult(result);

  @override
  Widget build(BuildContext context) => Consumer<TipsController>(
        builder: (context, controller, _) {
          if (controller.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final summary = controller.summary;
          if (summary == null) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 24,
                ),
                child: TipsEmptyState(
                  onLoadDemo: () => controller.updateResult(
                    AlacenaAnalysisResult.mock(mode: ScanMode.pantry),
                  ),
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 96),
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
                const SizedBox(height: 4),
                Text(
                  summary.headline,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 20),
                RingsSummaryCard(summary: summary),
                const SizedBox(height: 28),
                TipsSectionHeader(
                  title: 'Tips para hoy',
                  trailing:
                      '${controller.doneTipsCount} de ${summary.tips.length} hechos',
                ),
                const SizedBox(height: 12),
                for (final tip in summary.tips) ...[
                  TipTile(
                    tip: tip,
                    onToggle: () => controller.toggleTip(tip.id),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 18),
                const TipsSectionHeader(title: 'Retos'),
                const SizedBox(height: 12),
                for (final challenge in controller.challenges) ...[
                  ChallengeCard(
                    challenge: challenge,
                    onMarkToday: () =>
                        controller.markChallengeToday(challenge.id),
                    onReset: () => controller.resetChallenge(challenge.id),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      );
}
