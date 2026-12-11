import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_shell.dart';

/// Contenedor principal de la app conectado a AuthService y AiOrchestratorService.
/// Cada pestaña muestra una vista funcional base hasta que el equipo conecte
/// sus pantallas finales en home/, nutrition/, tips/, auth/ y capture/.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.onBackToLanding});

  final VoidCallback? onBackToLanding;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tabIndex = 0;
  final ImagePicker _picker = ImagePicker();

  Future<void> _openScanSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Nuevo escaneo',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Elegí una foto de tu alacena/heladera o de un plato servido.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _pickAndAnalyze(ScanMode.pantry);
                  },
                  icon: const Icon(Icons.kitchen_rounded),
                  label: const Text('Escanear alacena / heladera'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _pickAndAnalyze(ScanMode.meal);
                  },
                  icon: const Icon(Icons.restaurant_rounded),
                  label: const Text('Escanear plato de comida'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    _runSampleAnalysis(ScanMode.pantry);
                  },
                  child: const Text('Probar análisis rápido sin foto'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _pickAndAnalyze(ScanMode mode) async {
    final orchestrator = context.read<AiOrchestratorService>();
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;

    if (mode == ScanMode.pantry) {
      await orchestrator.analyzePantry(imageBytes: bytes);
    } else {
      await orchestrator.analyzeMealPlate(imageBytes: bytes);
    }
  }

  Future<void> _runSampleAnalysis(ScanMode mode) async {
    final orchestrator = context.read<AiOrchestratorService>();
    if (mode == ScanMode.pantry) {
      await orchestrator.analyzePantry(notes: 'Alacena demo');
    } else {
      await orchestrator.analyzeMealPlate(notes: 'Plato demo');
    }
  }

  @override
  Widget build(BuildContext context) {
    final orchestrator = context.watch<AiOrchestratorService>();
    final result = orchestrator.lastResult ??
        AlacenaAnalysisResult.mock(
          mode: ScanMode.pantry,
          engineUsed: 'Vista previa demo',
        );

    return ResponsiveShell(
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Row(
            children: [
              Icon(Icons.eco_rounded, color: AppColors.primary, size: 22),
              SizedBox(width: 8),
              Text(
                'Alacena',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          actions: [
            if (widget.onBackToLanding != null)
              TextButton(
                onPressed: widget.onBackToLanding,
                child: const Text('Inicio web'),
              ),
          ],
        ),
        body: orchestrator.isProcessing
            ? _PipelineProgressView(steps: orchestrator.steps)
            : IndexedStack(
                index: _tabIndex,
                children: [
                  // Slot Natanael: lib/screens/home/
                  _HomeSummaryTab(result: result, onScanTap: _openScanSheet),
                  // Slot ProPlayer: lib/screens/nutrition/
                  _NutritionTab(result: result),
                  // Slot Starfire: lib/screens/tips/
                  _TipsTab(result: result),
                  // Slot Anne/mort4mc: lib/screens/auth/ + settings IA
                  const _ProfileAndAiTab(),
                ],
              ),
        floatingActionButton: FloatingActionButton(
          onPressed: orchestrator.isProcessing ? null : _openScanSheet,
          tooltip: 'Escanear alacena o plato',
          child: const Icon(Icons.camera_alt_rounded),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tabIndex,
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primary.withValues(alpha: 0.14),
          onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary),
              label: 'Inicio',
            ),
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu_outlined),
              selectedIcon: Icon(
                Icons.restaurant_menu_rounded,
                color: AppColors.primary,
              ),
              label: 'Nutrición',
            ),
            NavigationDestination(
              icon: Icon(Icons.recycling_outlined),
              selectedIcon: Icon(
                Icons.recycling_rounded,
                color: AppColors.primary,
              ),
              label: 'Tips',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(
                Icons.person_rounded,
                color: AppColors.primary,
              ),
              label: 'Perfil',
            ),
          ],
        ),
      ),
    );
  }
}

class _PipelineProgressView extends StatelessWidget {
  const _PipelineProgressView({required this.steps});

  final List<PipelineStep> steps;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Analizando con agentes...',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Procesando ingredientes, macros y plan sin desperdicio.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 20),
        for (final step in steps) ...[
          Card(
            child: ListTile(
              leading: step.status == PipelineStepStatus.done
                  ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                  : step.status == PipelineStepStatus.working
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Icon(
                          Icons.radio_button_unchecked_rounded,
                          color: AppColors.textSecondary,
                        ),
              title: Text(
                step.title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(step.subtitle),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _HomeSummaryTab extends StatelessWidget {
  const _HomeSummaryTab({required this.result, required this.onScanTap});

  final AlacenaAnalysisResult result;
  final VoidCallback onScanTap;

  Future<void> _shareOnWhatsApp() async {
    final text = Uri.encodeComponent(result.toWhatsAppShoppingText());
    await launchUrl(
      Uri.parse('https://wa.me/?text=$text'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final nutrition = result.dailyNutrition;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        result.summaryTitle,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        result.engineUsed,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${nutrition.kcal}',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Text(
                            'kcal diarias estimadas',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: (nutrition.utilizationScore / 100).clamp(0.1, 1.0),
                            strokeWidth: 7,
                            backgroundColor: AppColors.surfaceMuted,
                            color: AppColors.calories,
                          ),
                          Text(
                            nutrition.grade,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _MacroBox(
                      label: 'Proteína',
                      value: '${nutrition.proteinGrams}g',
                      color: AppColors.protein,
                    ),
                    const SizedBox(width: 8),
                    _MacroBox(
                      label: 'Carbos',
                      value: '${nutrition.carbsGrams}g',
                      color: AppColors.carbs,
                    ),
                    const SizedBox(width: 8),
                    _MacroBox(
                      label: 'Grasas',
                      value: '${nutrition.fatGrams}g',
                      color: AppColors.fat,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Text(
              'Comidas sugeridas',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: onScanTap,
              icon: const Icon(Icons.add_a_photo_outlined, size: 18),
              label: const Text('Escanear'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final meal in result.meals) ...[
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: const Icon(
                  Icons.restaurant_rounded,
                  color: AppColors.primary,
                ),
              ),
              title: Text(
                meal.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                '${meal.day} · ${meal.nutrition.kcal} kcal · '
                'P:${meal.nutrition.proteinGrams}g '
                'C:${meal.nutrition.carbsGrams}g '
                'G:${meal.nutrition.fatGrams}g',
              ),
              trailing: Chip(
                label: Text(meal.nutrition.grade),
                visualDensity: VisualDensity.compact,
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (result.shoppingList.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Lista de compras faltante',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final item in result.shoppingList)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(child: Text('${item.name} (${item.quantity})')),
                          Text(
                            '${item.estimatedPrice.toStringAsFixed(0)} ${result.currency}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _shareOnWhatsApp,
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Enviar lista por WhatsApp'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MacroBox extends StatelessWidget {
  const _MacroBox({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NutritionTab extends StatelessWidget {
  const _NutritionTab({required this.result});

  final AlacenaAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        const Text(
          'Detalle nutricional y recetas',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        for (final meal in result.meals) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          meal.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${meal.nutrition.grade} · ${meal.nutrition.utilizationScore}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${meal.minutes} min · ${meal.nutrition.kcal} kcal',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final ing in meal.ingredients)
                        Chip(
                          label: Text(ing, style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  if (meal.steps.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    for (var i = 0; i < meal.steps.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('${i + 1}. ${meal.steps[i]}'),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _TipsTab extends StatelessWidget {
  const _TipsTab({required this.result});

  final AlacenaAnalysisResult result;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: CircularProgressIndicator(
                          value: (result.dailyNutrition.utilizationScore / 100)
                              .clamp(0.1, 1.0),
                          strokeWidth: 7,
                          color: AppColors.primary,
                          backgroundColor: AppColors.surfaceMuted,
                        ),
                      ),
                      const SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          value: 0.75,
                          strokeWidth: 6,
                          color: AppColors.cameraAccent,
                          backgroundColor: AppColors.surfaceMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${result.wasteAvoidedKg.toStringAsFixed(1)} kg evitados',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Comida rescatada priorizando ingredientes próximos a vencer.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Ingredientes en alacena',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final item in result.ingredients) ...[
          Card(
            child: ListTile(
              title: Text(
                item.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(item.quantity),
              trailing: item.expiresInDays != null
                  ? Chip(
                      label: Text('Vence en ${item.expiresInDays}d'),
                      visualDensity: VisualDensity.compact,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 12),
        const Text(
          'Consejos cero desperdicio',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        for (final tip in result.zeroWasteTips) ...[
          Card(
            child: ListTile(
              leading: const Icon(Icons.tips_and_updates_rounded, color: AppColors.primary),
              title: Text(tip),
            ),
          ),
          const SizedBox(height: 6),
        ],
      ],
    );
  }
}

class _ProfileAndAiTab extends StatefulWidget {
  const _ProfileAndAiTab();

  @override
  State<_ProfileAndAiTab> createState() => _ProfileAndAiTabState();
}

class _ProfileAndAiTabState extends State<_ProfileAndAiTab> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _geminiCtrl = TextEditingController();
  final _groqCtrl = TextEditingController();
  bool _isRegister = false;
  String? _authMessage;

  @override
  void initState() {
    super.initState();
    final cfg = context.read<AiConfigService>();
    _geminiCtrl.text = cfg.geminiApiKey;
    _groqCtrl.text = cfg.groqApiKey;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _geminiCtrl.dispose();
    _groqCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final auth = context.read<AuthService>();
    setState(() => _authMessage = null);
    try {
      if (_isRegister) {
        await auth.register(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      } else {
        await auth.login(
          email: _emailCtrl.text,
          password: _passCtrl.text,
        );
      }
    } catch (e) {
      setState(() => _authMessage = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final config = context.watch<AiConfigService>();
    final orchestrator = context.watch<AiOrchestratorService>();
    final user = auth.currentUser;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: user != null
                ? Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                        child: const Icon(Icons.person_rounded, color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              user.isGuest ? 'Modo invitado activo' : user.email,
                              style: const TextStyle(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: auth.logout,
                        child: const Text('Salir'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _isRegister ? 'Crear cuenta local' : 'Iniciar sesión',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_isRegister) ...[
                        TextField(
                          controller: _nameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Nombre',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextField(
                        controller: _emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Correo',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Contraseña',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      if (_authMessage != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _authMessage!,
                          style: const TextStyle(color: AppColors.protein),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _submitAuth,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                        ),
                        child: Text(_isRegister ? 'Registrarme' : 'Entrar'),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          TextButton(
                            onPressed: () =>
                                setState(() => _isRegister = !_isRegister),
                            child: Text(
                              _isRegister
                                  ? 'Ya tengo cuenta'
                                  : 'Crear cuenta nueva',
                            ),
                          ),
                          TextButton(
                            onPressed: auth.continueAsGuest,
                            child: const Text('Entrar como invitado'),
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Motor de IA (Nube + Local)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<AiMode>(
                  initialValue: config.mode,
                  decoration: const InputDecoration(
                    labelText: 'Modo activo',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: AiMode.auto,
                      child: Text('Automático (Local → Gemini → Groq → Demo)'),
                    ),
                    DropdownMenuItem(
                      value: AiMode.geminiCloud,
                      child: Text('Google Gemini Flash (Nube)'),
                    ),
                    DropdownMenuItem(
                      value: AiMode.groqCloud,
                      child: Text('Groq Vision (Nube)'),
                    ),
                    DropdownMenuItem(
                      value: AiMode.cactusLocal,
                      child: Text('Cactus Offline (Móvil gama baja)'),
                    ),
                    DropdownMenuItem(
                      value: AiMode.ollamaLocal,
                      child: Text('Ollama (PC / Túnel local)'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) config.update(mode: value);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _geminiCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Gemini API Key (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _groqCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Groq API Key (opcional)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: () {
                    config.update(
                      geminiApiKey: _geminiCtrl.text,
                      groqApiKey: _groqCtrl.text,
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Configuración guardada')),
                    );
                  },
                  child: const Text('Guardar API Keys'),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Modelos offline para teléfono gama baja (Cactus)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                if (!orchestrator.isLocalAiSupported)
                  const Text(
                    'Estás en Web: los modelos offline (LFM2-VL 450M / Gemma 3 270M) se descargan desde el APK Android.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  )
                else ...[
                  for (final model in AiConfigService.recommendedLowEndModels)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(model.name),
                      subtitle: Text(model.description),
                      trailing: FilledButton.tonal(
                        onPressed: () => orchestrator.prepareLocalModel(model.slug),
                        child: Text(
                          orchestrator.loadedLocalModel == model.slug
                              ? 'Listo'
                              : '${model.sizeMb} MB',
                        ),
                      ),
                    ),
                  if (orchestrator.localDownloadStatus != null)
                    Text(
                      orchestrator.localDownloadStatus!,
                      style: const TextStyle(fontSize: 12, color: AppColors.primary),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
