import 'package:flutter/foundation.dart' show Uint8List;
import 'package:material_ui/material_ui.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/status_pill.dart';
import 'widgets/ui_kit.dart';

/// Revisión de lo que detectó la IA antes de guardarlo en la despensa.
///
/// El usuario corrige nombres y cantidades, quita lo que esté mal o agrega lo
/// que faltó. Solo al tocar "Agregar N a mi despensa" se llama a [onConfirm]
/// (contrato `ScanLauncher` de Natanael: la despensa confía en que lo
/// recibido ya fue revisado).
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({
    super.key,
    required this.items,
    required this.onConfirm,
    this.imageBytes,
    this.expiryWarningDays = 3,
    this.onRetake,
    this.title = 'Revisar',
    this.isDemoResult = false,
  });

  final List<DetectedIngredient> items;

  /// Guarda lo confirmado. Si lanza un error, la pantalla lo muestra y deja
  /// reintentar sin perder lo editado.
  final Future<void> Function(List<DetectedIngredient> items) onConfirm;

  final Uint8List? imageBytes;

  /// Días de aviso del Perfil: con menos días, la etiqueta se pone ámbar.
  final int expiryWarningDays;

  /// "Tomar otra foto". Si es `null`, se oculta.
  final VoidCallback? onRetake;

  final String title;

  /// `true` si la IA no respondió y el servicio entregó ingredientes de
  /// ejemplo (`AlacenaAnalysisResult.usedFallback`). En ese caso no se deja
  /// guardar: la despensa real nunca recibe datos inventados.
  final bool isDemoResult;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewRow {
  _ReviewRow({String name = '', String quantity = '', this.expiresInDays})
    : name = TextEditingController(text: name),
      quantity = TextEditingController(text: quantity);

  final Key key = UniqueKey();
  final TextEditingController name;
  final TextEditingController quantity;
  final FocusNode focus = FocusNode();
  final int? expiresInDays;

  bool get isValid => name.text.trim().isNotEmpty;

  DetectedIngredient toDetected() => DetectedIngredient(
    name: name.text.trim(),
    quantity: quantity.text.trim().isEmpty ? '1 unidad' : quantity.text.trim(),
    expiresInDays: expiresInDays,
  );

  void dispose() {
    name.dispose();
    quantity.dispose();
    focus.dispose();
  }
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final List<_ReviewRow> _rows = [
    for (final item in widget.items)
      _ReviewRow(
        name: item.name,
        quantity: item.quantity,
        expiresInDays: item.expiresInDays,
      ),
  ];

  /// Filas quitadas: se liberan al cerrar la pantalla (permiten "Deshacer").
  final List<_ReviewRow> _removed = [];

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    for (final row in _rows) {
      row.name.addListener(_refresh);
    }
  }

  @override
  void dispose() {
    for (final row in [..._rows, ..._removed]) {
      row.dispose();
    }
    super.dispose();
  }

  void _refresh() => setState(() {});

  int get _validCount => _rows.where((r) => r.isValid).length;

  void _remove(_ReviewRow row) {
    final index = _rows.indexOf(row);
    if (index == -1) return;
    setState(() {
      _rows.removeAt(index);
      _removed.add(row);
    });
    final label = row.name.text.trim().isEmpty
        ? 'la fila'
        : row.name.text.trim();
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Quitaste $label'),
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () {
            if (!mounted || _rows.contains(row)) return;
            setState(() {
              _removed.remove(row);
              _rows.insert(index.clamp(0, _rows.length), row);
            });
          },
        ),
      ),
    );
  }

  void _addRow() {
    final row = _ReviewRow()..name.addListener(_refresh);
    setState(() => _rows.add(row));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) row.focus.requestFocus();
    });
  }

  Future<void> _confirm() async {
    final items = [
      for (final row in _rows)
        if (row.isValid) row.toDetected(),
    ];
    if (items.isEmpty || _saving || widget.isDemoResult) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onConfirm(items);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'No pudimos guardar. Intenta de nuevo.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = _validCount;
    final reduce = reduceMotionOf(context);

    return GlassPage(
      title: widget.title,
      bottomBar: GlassBottomBar(
        children: [
          if (_error case final error?) ...[
            InlineError(error),
            const SizedBox(height: 8),
          ],
          if (widget.isDemoResult) ...[
            const InlineError(
              'La IA no respondió y estos ingredientes son de ejemplo, '
              'así que no se guardan. Toma otra foto o carga tu clave de IA '
              'en Perfil.',
              key: Key('review-demo-warning'),
            ),
            if (widget.onRetake != null) ...[
              const SizedBox(height: 8),
              PrimaryActionButton(
                key: const Key('review-demo-retake'),
                label: 'Tomar otra foto',
                icon: Icons.photo_camera_outlined,
                onPressed: widget.onRetake,
              ),
            ],
          ] else
            PrimaryActionButton(
              key: const Key('review-confirm'),
              label: count == 1
                  ? 'Agregar 1 a mi despensa'
                  : 'Agregar $count a mi despensa',
              icon: Icons.inventory_2_outlined,
              busy: _saving,
              onPressed: count == 0 ? null : _confirm,
            ),
          if (!widget.isDemoResult && count == 0 && _rows.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Escribe al menos un nombre para continuar.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            StaggeredEntrance(
              index: 0,
              child: _Header(image: widget.imageBytes, validCount: count),
            ),
            const SizedBox(height: 16),
            StaggeredEntrance(
              index: 1,
              child: AnimatedSize(
                duration: reduce ? Duration.zero : kPressDuration,
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: _rows.isEmpty
                    ? _EmptyState(onAdd: _addRow, onRetake: widget.onRetake)
                    : AnneCard(
                        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                        child: Column(
                          children: [
                            for (var i = 0; i < _rows.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 4,
                                  endIndent: 8,
                                  color: AppColors.border,
                                ),
                              _RowTile(
                                key: _rows[i].key,
                                row: _rows[i],
                                index: i,
                                warningDays: widget.expiryWarningDays,
                                enabled: !_saving,
                                onRemove: () => _remove(_rows[i]),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
            ),
            if (_rows.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PressScale(
                    enabled: !_saving,
                    child: OutlinedButton.icon(
                      key: const Key('review-add'),
                      onPressed: _saving ? null : _addRow,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(kControlRadius),
                        ),
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          14,
                          0,
                          16,
                          0,
                        ),
                        minimumSize: const Size(48, 44),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 20),
                      label: const Text('Agregar otro'),
                    ),
                  ),
                  if (widget.onRetake != null)
                    PressScale(
                      enabled: !_saving,
                      child: TextButton.icon(
                        onPressed: _saving ? null : widget.onRetake,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(kControlRadius),
                          ),
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            14,
                            0,
                            16,
                            0,
                          ),
                          minimumSize: const Size(48, 44),
                        ),
                        icon: const Icon(Icons.photo_camera_outlined, size: 20),
                        label: const Text('Tomar otra foto'),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.image, required this.validCount});

  final Uint8List? image;
  final int validCount;

  @override
  Widget build(BuildContext context) {
    final countPrefix = validCount == 0
        ? ''
        : validCount == 1
        ? '1 ingrediente · '
        : '$validCount ingredientes · ';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (image != null) ...[
          // Contorno interno de 1 px (negro/blanco al 10 % según tema).
          Container(
            width: 56,
            height: 56,
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: imageOutlineColor(context)),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                image!,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Revisa lo que encontramos',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${countPrefix}Corrige o quita lo que no esté bien antes de guardarlo.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.35,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RowTile extends StatelessWidget {
  const _RowTile({
    super.key,
    required this.row,
    required this.index,
    required this.warningDays,
    required this.enabled,
    required this.onRemove,
  });

  final _ReviewRow row;
  final int index;
  final int warningDays;
  final bool enabled;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final pill = _expiryPill(row.expiresInDays, warningDays);
    final name = row.name.text.trim();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  key: Key('review-name-$index'),
                  controller: row.name,
                  focusNode: row.focus,
                  enabled: enabled,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  decoration: _dense('Ingrediente'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TextField(
                  key: Key('review-qty-$index'),
                  controller: row.quantity,
                  enabled: enabled,
                  textInputAction: TextInputAction.done,
                  decoration: _dense('Cantidad', hint: '1 unidad'),
                ),
              ),
              const SizedBox(width: 2),
              PressScale(
                enabled: enabled,
                child: IconButton(
                  tooltip: name.isEmpty ? 'Quitar fila' : 'Quitar $name',
                  onPressed: enabled ? onRemove : null,
                  style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          if (pill != null) ...[const SizedBox(height: 8), pill],
        ],
      ),
    );
  }

  static InputDecoration _dense(String label, {String? hint}) {
    return alacenaInputDecoration(label: label, hint: hint).copyWith(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    );
  }

  /// Etiqueta de vencimiento con los colores de disponibilidad del equipo.
  static Widget? _expiryPill(int? days, int warningDays) {
    if (days == null) return null;
    final (String label, Color color) = switch (days) {
      < 0 => ('Vencido', AppColors.missing),
      0 => ('Vence hoy', AppColors.low),
      1 => ('Vence mañana', AppColors.low),
      _ when days <= warningDays => ('Vence en $days días', AppColors.low),
      _ => ('Dura $days días', AppColors.textSecondary),
    };
    return StatusPill(label: label, color: color, icon: Icons.schedule_rounded);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd, required this.onRetake});

  final VoidCallback onAdd;
  final VoidCallback? onRetake;

  @override
  Widget build(BuildContext context) {
    return AnneCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.search_off_rounded,
              size: 30,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No encontramos ingredientes',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Puedes agregarlos a mano o tomar otra foto con más luz.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          PrimaryActionButton(
            key: const Key('review-empty-add'),
            label: 'Agregar a mano',
            icon: Icons.edit_outlined,
            tonal: true,
            onPressed: onAdd,
          ),
          if (onRetake != null) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: onRetake,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                minimumSize: const Size(48, 48),
              ),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Tomar otra foto'),
            ),
          ],
        ],
      ),
    );
  }
}
