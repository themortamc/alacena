import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Fila que se despliega al tocarla: sirve para esconder explicaciones
/// largas ("¿Cómo se calcula?") o detalles secundarios sin quitarlos.
class ExpandableTile extends StatefulWidget {
  const ExpandableTile({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    this.initiallyExpanded = false,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 14, 14),
    this.card = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget child;
  final bool initiallyExpanded;
  final EdgeInsetsGeometry padding;

  /// Si es `false` se dibuja sin superficie (para meterla dentro de otra
  /// tarjeta).
  final bool card;

  @override
  State<ExpandableTile> createState() => _ExpandableTileState();
}

class _ExpandableTileState extends State<ExpandableTile> {
  late bool _open = widget.initiallyExpanded;

  void _toggle() => setState(() => _open = !_open);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = Duration(milliseconds: reduceMotion ? 0 : 220);
    final header = Semantics(
      button: true,
      expanded: _open,
      child: Pressable(
        onTap: _toggle,
        pressedScale: 1,
        child: Padding(
          padding: widget.padding,
          child: Row(
            children: [
              if (widget.icon != null) ...[
                Icon(widget.icon, size: 20, color: AppColors.textSecondary),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: AppType.label.copyWith(fontSize: 15),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.footnote,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: duration,
                curve: Curves.easeOut,
                child: Icon(
                  CupertinoIcons.chevron_down,
                  size: 16,
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final body = AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: _open
          ? Padding(
              padding: EdgeInsets.fromLTRB(
                widget.icon != null ? 48 : 16,
                0,
                16,
                16,
              ),
              child: widget.child,
            )
          : const SizedBox(width: double.infinity),
    );

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [header, body],
    );
    if (!widget.card) return content;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.line),
      ),
      child: content,
    );
  }
}

/// Muestra las primeras [initialCount] filas y un botón "Ver N más" para
/// desplegar el resto. Evita pantallas eternas con listas largas.
class ShowMoreList extends StatefulWidget {
  const ShowMoreList({
    super.key,
    required this.children,
    this.initialCount = 4,
    this.spacing = 10,
    this.moreLabel,
  });

  final List<Widget> children;
  final int initialCount;
  final double spacing;

  /// Texto del botón; por defecto "Ver N más".
  final String Function(int hidden)? moreLabel;

  @override
  State<ShowMoreList> createState() => _ShowMoreListState();
}

class _ShowMoreListState extends State<ShowMoreList> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final total = widget.children.length;
    final hidden = total - widget.initialCount;
    final visible = _all || hidden <= 0
        ? widget.children
        : widget.children.take(widget.initialCount).toList();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return AnimatedSize(
      duration: Duration(milliseconds: reduceMotion ? 0 : 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) SizedBox(height: widget.spacing),
            visible[i],
          ],
          if (hidden > 0) ...[
            const SizedBox(height: 4),
            Align(
              child: CupertinoButton(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                minimumSize: const Size(44, 40),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _all = !_all);
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _all
                          ? 'Ver menos'
                          : widget.moreLabel?.call(hidden) ?? 'Ver $hidden más',
                      style: AppType.label.copyWith(
                        color: AppColors.buttonPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _all
                          ? CupertinoIcons.chevron_up
                          : CupertinoIcons.chevron_down,
                      size: 14,
                      color: AppColors.buttonPrimary,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
