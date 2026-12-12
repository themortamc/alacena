import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import 'capture_request.dart';
import 'progress_screen.dart';
import 'widgets/ui_kit.dart';

/// Devuelve los bytes de la imagen elegida, o `null` si el usuario canceló.
typedef ImageBytesPicker = Future<Uint8List?> Function(ImageSource source);

Future<Uint8List?> _defaultPicker(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    preferredCameraDevice: CameraDevice.rear,
    maxWidth: 1600,
    imageQuality: 85,
  );
  return file?.readAsBytes();
}

/// Pantalla de captura: modo Alacena/Plato, foto, formulario y "Analizar".
///
/// No navega a pantallas de otros módulos: al terminar el análisis llama a
/// [onResult] y quien coordina la navegación decide a dónde ir.
class CaptureScreen extends StatefulWidget {
  const CaptureScreen({
    super.key,
    this.initialMode = ScanMode.pantry,
    required this.onResult,
    this.onResultWithRequest,
    this.pickImage,
    this.title = 'Escanear',
    this.lockMode = false,
    this.intro,
    this.initialPeople,
    this.initialRestrictions = const {},
    this.hiddenNotes = '',
    this.resultActionLabel = 'Ver resultado',
    this.packaged = false,
  });

  final ScanMode initialMode;
  final ValueChanged<AlacenaAnalysisResult> onResult;

  /// Si se pasa, se usa en vez de [onResult] y recibe también lo que se envió
  /// (foto y notas), por ejemplo para volver a estimar con más detalles.
  final void Function(AlacenaAnalysisResult result, CaptureRequest request)?
      onResultWithRequest;

  /// Solo para pruebas; por defecto usa `image_picker`.
  final ImageBytesPicker? pickImage;

  /// El modo plato es de un envoltorio o paquete (cambia los textos y lo que se pide a la IA).
  final bool packaged;

  final String title;

  /// Oculta el selector Alacena/Plato (cuando el modo ya se eligió antes,
  /// por ejemplo en la hoja de cámara de Inicio).
  final bool lockMode;

  /// Pista breve dentro del recuadro de foto; si es `null` se usa la del modo.
  final String? intro;

  /// Valores iniciales tomados del Perfil (si existe).
  final int? initialPeople;
  final Set<String> initialRestrictions;

  /// Contexto para la IA que el usuario no ve (ver [CaptureRequest]).
  final String hiddenNotes;

  /// Texto del botón de la tarjeta de resultado.
  final String resultActionLabel;

  @override
  State<CaptureScreen> createState() => _CaptureScreenState();
}

class _CaptureScreenState extends State<CaptureScreen> {
  late ScanMode _mode = widget.initialMode;
  Uint8List? _imageBytes;
  bool _picking = false;

  final _notesController = TextEditingController();
  final _budgetController = TextEditingController(
    text: _formatBudget(
      CaptureDefaults.weeklyBudget[CaptureDefaults.currency]!,
    ),
  );

  late int _people = (widget.initialPeople ?? CaptureDefaults.people).clamp(
    CaptureDefaults.minPeople,
    CaptureDefaults.maxPeople,
  );
  String _currency = CaptureDefaults.currency;
  String _goal = CaptureDefaults.goals.first;
  late final Set<String> _restrictions = {
    ...widget.initialRestrictions.where(CaptureDefaults.restrictions.contains),
  };

  /// "Ajustar mi plan" empieza cerrado: se puede analizar con un toque.
  bool _planOpen = false;

  @override
  void initState() {
    super.initState();
    _notesController.addListener(_refresh);
    _budgetController.addListener(_refresh);
    if (widget.pickImage == null &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      _recoverLostAndroidImage();
    }
  }

  /// En Android con poca memoria, el sistema puede cerrar la actividad mientras
  /// el usuario toma la foto con la cámara nativa; `retrieveLostData` la recupera.
  Future<void> _recoverLostAndroidImage() async {
    try {
      final response = await ImagePicker().retrieveLostData();
      if (response.isEmpty || response.file == null || !mounted) return;
      final bytes = await response.file!.readAsBytes();
      if (mounted) setState(() => _imageBytes = bytes);
    } catch (_) {
      // Si el dispositivo no soporta recuperación, el usuario puede reintentar.
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  static String _formatBudget(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  double? get _budget =>
      double.tryParse(_budgetController.text.trim().replaceAll(',', '.'));

  bool get _budgetValid => (_budget ?? 0) > 0;

  CaptureRequest get _request => CaptureRequest(
    mode: _mode,
    imageBytes: _imageBytes,
    notes: _notesController.text,
    hiddenNotes: widget.hiddenNotes,
    packaged: widget.packaged,
    people: _people,
    weeklyBudget: _budget ?? 0,
    currency: _currency,
    goal: _goal,
    restrictions: CaptureDefaults.restrictions
        .where(_restrictions.contains)
        .toList(),
  );

  bool get _canAnalyze =>
      !_picking &&
      _request.hasInput &&
      (_mode == ScanMode.meal || _budgetValid);

  void _changeCurrency(String currency) {
    final previousDefault = CaptureDefaults.weeklyBudget[_currency];
    // Si el usuario no tocó el presupuesto, lo adaptamos a la nueva moneda.
    if (previousDefault != null && _budget == previousDefault) {
      _budgetController.text = _formatBudget(
        CaptureDefaults.weeklyBudget[currency]!,
      );
    }
    setState(() => _currency = currency);
  }

  Future<void> _pick(ImageSource source) async {
    setState(() => _picking = true);
    try {
      final bytes = await (widget.pickImage ?? _defaultPicker)(source);
      if (!mounted) return;
      if (bytes != null) setState(() => _imageBytes = bytes);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            source == ImageSource.camera
                ? 'No pudimos abrir la cámara. Revisa los permisos o usa Galería.'
                : 'No pudimos abrir la galería. Intenta de nuevo.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _analyze() {
    if (!_canAnalyze) return;
    FocusScope.of(context).unfocus();
    // Se vuelve a proveer el servicio: la ruta nueva puede quedar fuera del
    // provider que envuelve a esta pantalla (p. ej. en el Navigator raíz).
    final ai = context.read<AiOrchestratorService>();
    final request = _request;
    final withRequest = widget.onResultWithRequest;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<AiOrchestratorService>.value(
          value: ai,
          child: ProgressScreen(
            request: request,
            onResult: withRequest == null
                ? widget.onResult
                : (result) => withRequest(result, request),
            resultActionLabel: widget.resultActionLabel,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPantry = _mode == ScanMode.pantry;
    final textTheme = Theme.of(context).textTheme;
    final accent = _ModeSwitch.colorOf(_mode);
    final photoHint = widget.intro ??
        (isPantry
            ? 'Enfoca tu alacena o refrigerador'
            : widget.packaged
                ? 'Apunta a la tabla nutricional del envoltorio'
                : 'Enfoca tu plato desde arriba con buena luz');

    return GlassPage(
      title: widget.title,
      bottomBar: _bottomBar(textTheme),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (!widget.lockMode) ...[
              _ModeSwitch(
                key: const Key('capture-mode'),
                mode: _mode,
                onChanged: (mode) => setState(() => _mode = mode),
              ),
              const SizedBox(height: 12),
            ],
            StaggeredEntrance(
              index: 0,
              child: _PhotoCard(
                imageBytes: _imageBytes,
                busy: _picking,
                onCamera: () => _pick(ImageSource.camera),
                onGallery: () => _pick(ImageSource.gallery),
                onRemove: () => setState(() => _imageBytes = null),
                accent: accent,
                hint: photoHint,
              ),
            ),
            const SizedBox(height: 12),
            StaggeredEntrance(
              index: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _notesField(isPantry),
                  if (_notesController.text.trim().isEmpty) ...[
                    const SizedBox(height: 8),
                    _QuickNoteChips(
                      suggestions: _quickSuggestions(isPantry),
                      accent: accent,
                      onSelected: (value) {
                        _notesController.text = value;
                        _notesController.selection = TextSelection.collapsed(
                          offset: value.length,
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
            if (isPantry) ...[
              const SizedBox(height: 12),
              _PlanToggle(
                open: _planOpen,
                summary: _planSummary,
                hasError: !_budgetValid,
                onTap: () => setState(() => _planOpen = !_planOpen),
              ),
              AnimatedSize(
                duration: reduceMotionOf(context)
                    ? Duration.zero
                    : kEnterDuration,
                curve: kEaseEmphasized,
                alignment: Alignment.topCenter,
                child: !_planOpen
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: _PantryFormCard(
                          people: _people,
                          onPeopleChanged: (v) => setState(() => _people = v),
                          budgetController: _budgetController,
                          budgetError: _budgetValid
                              ? null
                              : 'Ingresa un monto mayor a 0',
                          currency: _currency,
                          onCurrencyChanged: _changeCurrency,
                          goal: _goal,
                          onGoalChanged: (v) => setState(() => _goal = v),
                          restrictions: _restrictions,
                          onRestrictionToggled: (r, selected) => setState(() {
                            selected
                                ? _restrictions.add(r)
                                : _restrictions.remove(r);
                          }),
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<String> _quickSuggestions(bool isPantry) {
    if (isPantry) {
      return const [
        'Arroz, huevos y espinaca',
        'Pollo, tomate y cebolla',
        'Leche, avena y plátano',
      ];
    }
    if (widget.packaged) {
      return const [
        'Galletas de avena · 4 piezas',
        'Yogur griego · 1 envase',
      ];
    }
    return const [
      'Pollo a la plancha con arroz',
      'Ensalada con aguacate y huevo',
    ];
  }

  /// Resumen de "Ajustar mi plan" para verlo sin abrir la sección.
  String get _planSummary {
    final people = _people == 1 ? '1 persona' : '$_people personas';
    final budget = _budgetValid
        ? '\$${_formatBudget(_budget!)} $_currency'
        : 'sin presupuesto';
    return [people, budget, ..._restrictions].join(' · ');
  }

  Widget _notesField(bool isPantry) {
    return TextField(
      key: const Key('capture-notes'),
      controller: _notesController,
      minLines: 2,
      maxLines: 4,
      textCapitalization: TextCapitalization.sentences,
      decoration: alacenaInputDecoration(
        label: isPantry
            ? '¿Qué tienes o qué necesitas?'
            : widget.packaged
                ? 'Describe el producto'
                : 'Describe el plato',
        hint: isPantry
            ? 'Ej.: arroz, huevos y espinaca que vence pronto'
            : widget.packaged
                ? 'Ej.: galletitas de avena, voy a comer 4'
                : 'Ej.: pollo a la plancha (150 g) con arroz y 1 cda de aceite',
        helper: _imageBytes == null
            ? 'Sin foto, escribe al menos una nota para analizar.'
            : isPantry
                ? 'Opcional: ayuda a la IA a ser más precisa.'
                : widget.packaged
                    ? 'Opcional: si la etiqueta no se ve bien, di qué producto es y cuánto vas a comer.'
                    : 'Opcional, pero mejora la estimación: ingredientes, porción, aceite o salsas.',
      ),
    );
  }

  /// Por qué "Analizar" está desactivado (nunca solo el botón gris).
  String? get _blockedReason {
    if (!_request.hasInput) {
      return 'Agrega una foto o escribe qué tienes para continuar.';
    }
    if (_mode == ScanMode.pantry && !_budgetValid) {
      return 'Revisa el presupuesto en "Ajustar mi plan".';
    }
    return null;
  }

  /// Barra inferior de vidrio con "Analizar con IA".
  Widget _bottomBar(TextTheme textTheme) {
    return GlassBottomBar(
      children: [
        PrimaryActionButton(
          key: const Key('capture-analyze'),
          label: 'Analizar con IA',
          icon: Icons.auto_awesome_outlined,
          color: AppColors.cameraAccent,
          onPressed: _canAnalyze ? _analyze : null,
        ),
        if (_blockedReason case final reason?) ...[
          const SizedBox(height: 8),
          Text(
            reason,
            textAlign: TextAlign.center,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

/// Encabezado plegable de "Ajustar mi plan (opcional)" con un resumen de lo
/// elegido, para no tener que abrirlo.
class _PlanToggle extends StatelessWidget {
  const _PlanToggle({
    required this.open,
    required this.summary,
    required this.hasError,
    required this.onTap,
  });

  final bool open;
  final String summary;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final errorColor = Theme.of(context).colorScheme.error;
    return Semantics(
      button: true,
      expanded: open,
      child: PressScale(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kCardRadius),
            boxShadow: betterSurfaceShadows(context),
          ),
          child: Material(
            color: AppColors.glassFillStrong,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(kCardRadius),
              side: BorderSide(
                color: hasError ? errorColor : Colors.transparent,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: const Key('capture-plan-toggle'),
              onTap: onTap,
              child: Padding(
                // Radio externo 20 = 12 padding + 8 radio interno (concéntrico).
                padding: const EdgeInsets.all(kCardInnerPadding),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(kCardInnerRadius),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ajustar mi plan (opcional)',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            summary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              color: hasError
                                  ? errorColor
                                  : AppColors.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: open ? 0.5 : 0,
                      duration: reduce ? Duration.zero : kEnterDuration,
                      curve: kEaseEmphasized,
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Chips rápidos para rellenar una nota de ejemplo en un toque.
class _QuickNoteChips extends StatelessWidget {
  const _QuickNoteChips({
    required this.suggestions,
    required this.accent,
    required this.onSelected,
  });

  final List<String> suggestions;
  final Color accent;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < suggestions.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            PressScale(
              child: Material(
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  side: BorderSide(color: AppColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => onSelected(suggestions[i]),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      10,
                      7,
                      12,
                      7,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, size: 14, color: accent),
                        const SizedBox(width: 4),
                        Text(
                          suggestions[i],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Selector Alacena/Plato con una pastilla que se desliza.
/// Verde para Alacena y naranja para Plato (colores del equipo).
/// El cambio es frecuente: la pastilla se mueve en 150 ms.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({super.key, required this.mode, required this.onChanged});

  final ScanMode mode;
  final ValueChanged<ScanMode> onChanged;

  static Color colorOf(ScanMode m) =>
      m == ScanMode.pantry ? AppColors.primary : AppColors.calories;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final duration = reduce ? Duration.zero : kPressDuration;
    final isPantry = mode == ScanMode.pantry;

    Widget segment(ScanMode m, IconData icon, String label) {
      final selected = mode == m;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onChanged(m),
            child: SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? Colors.white : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  AnimatedDefaultTextStyle(
                    duration: duration,
                    style:
                        (Theme.of(context).textTheme.labelLarge ??
                                const TextStyle())
                            .copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textSecondary,
                            ),
                    child: Text(label),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glassFillStrong,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassStroke),
      ),
      child: Stack(
        children: [
          // Radio interno 12 = 16 externo − 4 de padding.
          AnimatedAlign(
            duration: duration,
            curve: Curves.easeOut,
            alignment: isPantry ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              child: AnimatedContainer(
                duration: duration,
                height: 48,
                decoration: BoxDecoration(
                  color: colorOf(mode),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: colorOf(mode).withValues(alpha: 0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Row(
            children: [
              segment(ScanMode.pantry, Icons.kitchen_outlined, 'Alacena'),
              segment(ScanMode.meal, Icons.restaurant_outlined, 'Plato'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({
    required this.imageBytes,
    required this.busy,
    required this.onCamera,
    required this.onGallery,
    required this.onRemove,
    required this.accent,
    required this.hint,
  });

  /// Color del modo: verde (Alacena) o naranja (Plato).
  final Color accent;
  final Uint8List? imageBytes;
  final bool busy;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final VoidCallback onRemove;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final reduce = reduceMotionOf(context);
    final duration = reduce ? Duration.zero : kPressDuration;
    final innerShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(kCardInnerRadius),
    );
    final hasImage = imageBytes != null;

    return AnneCard(
      padding: const EdgeInsets.all(kCardInnerPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(kCardInnerRadius),
            child: SizedBox(
              height: 180,
              child: hasImage
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Semantics(
                          image: true,
                          label: 'Foto seleccionada',
                          child: Image.memory(imageBytes!, fit: BoxFit.cover),
                        ),
                        // Contorno interno de 1 px (negro/blanco al 10 % según tema).
                        IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                kCardInnerRadius,
                              ),
                              border: Border.all(
                                color: imageOutlineColor(context),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          bottom: 10,
                          child: Container(
                            padding: const EdgeInsetsDirectional.fromSTEB(
                              8,
                              5,
                              10,
                              5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.62),
                              borderRadius: BorderRadius.circular(AppRadii.pill),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 5),
                                Text(
                                  'Foto lista',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: PressScale(
                            child: IconButton(
                              tooltip: 'Quitar foto',
                              onPressed: onRemove,
                              style: IconButton.styleFrom(
                                backgroundColor: Colors.black.withValues(
                                  alpha: 0.62,
                                ),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(40, 40),
                              ),
                              icon: const Icon(Icons.close_rounded, size: 20),
                            ),
                          ),
                        ),
                      ],
                    )
                  : PressScale(
                      enabled: !busy,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: busy ? null : onCamera,
                          borderRadius: BorderRadius.circular(kCardInnerRadius),
                          child: AnimatedContainer(
                            duration: duration,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(
                                kCardInnerRadius,
                              ),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.22),
                              ),
                            ),
                            child: Center(
                              child: busy
                                  ? CircularProgressIndicator(color: accent)
                                  : Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AnimatedContainer(
                                          duration: duration,
                                          width: 68,
                                          height: 68,
                                          decoration: BoxDecoration(
                                            color: accent.withValues(
                                              alpha: 0.14,
                                            ),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: accent.withValues(
                                                alpha: 0.24,
                                              ),
                                            ),
                                          ),
                                          child: Icon(
                                            Icons.add_a_photo_outlined,
                                            size: 30,
                                            color: accent,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Toca para agregar una foto',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                          ),
                                          child: Text(
                                            hint,
                                            textAlign: TextAlign.center,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: kCardInnerPadding),
          Row(
            children: [
              Expanded(
                child: PressScale(
                  enabled: !busy,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      shape: innerShape,
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        0,
                        16,
                        0,
                      ),
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: busy ? null : onCamera,
                    icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    label: Text(hasImage ? 'Otra foto' : 'Cámara'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PressScale(
                  enabled: !busy,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      shape: innerShape,
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        14,
                        0,
                        16,
                        0,
                      ),
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: accent,
                      side: BorderSide(color: accent.withValues(alpha: 0.45)),
                    ),
                    onPressed: busy ? null : onGallery,
                    icon: const Icon(Icons.photo_library_outlined, size: 20),
                    label: const Text('Galería'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PantryFormCard extends StatelessWidget {
  const _PantryFormCard({
    required this.people,
    required this.onPeopleChanged,
    required this.budgetController,
    required this.budgetError,
    required this.currency,
    required this.onCurrencyChanged,
    required this.goal,
    required this.onGoalChanged,
    required this.restrictions,
    required this.onRestrictionToggled,
  });

  final int people;
  final ValueChanged<int> onPeopleChanged;
  final TextEditingController budgetController;
  final String? budgetError;
  final String currency;
  final ValueChanged<String> onCurrencyChanged;
  final String goal;
  final ValueChanged<String> onGoalChanged;
  final Set<String> restrictions;
  final void Function(String restriction, bool selected) onRestrictionToggled;

  @override
  Widget build(BuildContext context) {
    return AnneCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: SectionLabel('Personas')),
              IconButton.outlined(
                tooltip: 'Una persona menos',
                onPressed: people > CaptureDefaults.minPeople
                    ? () => onPeopleChanged(people - 1)
                    : null,
                icon: const Icon(Icons.remove),
              ),
              SizedBox(
                width: 40,
                child: Semantics(
                  liveRegion: true,
                  label: people == 1 ? '1 persona' : '$people personas',
                  child: ExcludeSemantics(
                    child: Text(
                      '$people',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              IconButton.outlined(
                tooltip: 'Una persona más',
                onPressed: people < CaptureDefaults.maxPeople
                    ? () => onPeopleChanged(people + 1)
                    : null,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionLabel('Presupuesto semanal'),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: const Key('capture-budget'),
                  controller: budgetController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: alacenaInputDecoration(
                    label: 'Monto',
                    prefixText: r'$ ',
                    error: budgetError,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    for (final c in CaptureDefaults.currencies)
                      ButtonSegment(value: c, label: Text(c)),
                  ],
                  selected: {currency},
                  onSelectionChanged: (v) => onCurrencyChanged(v.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionLabel('Objetivo'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final g in CaptureDefaults.goals)
                ChoiceChip(
                  label: Text(g),
                  selected: goal == g,
                  onSelected: (_) => onGoalChanged(g),
                ),
            ],
          ),
          const SizedBox(height: 16),
          const SectionLabel('Restricciones (opcional)'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final r in CaptureDefaults.restrictions)
                FilterChip(
                  label: Text(r),
                  selected: restrictions.contains(r),
                  onSelected: (selected) => onRestrictionToggled(r, selected),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
