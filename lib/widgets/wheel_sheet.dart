import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

typedef Wheel = ({int count, int initial, String Function(int) label});

/// Ruedas de iOS en una hoja inferior. `null` si se cierra sin tocar "Listo".
Future<List<int>?> showWheels(BuildContext context, String title, List<Wheel> wheels) {
  final picked = [for (final w in wheels) w.initial];
  return showCupertinoModalPopup<List<int>>(
    context: context,
    // Fuera de un Scaffold no hay estilo de texto: sin esto sale subrayado en amarillo.
    builder: (ctx) => DefaultTextStyle(
      style: AppText.body,
      child: Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: AppText.headline)),
                  CupertinoButton(
                    onPressed: () => Navigator.pop(ctx, picked),
                    child: Text(
                      'Listo',
                      style: AppText.headline.copyWith(color: AppColors.calories),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 216,
              child: Row(
                children: [
                  for (final (n, w) in wheels.indexed)
                    Expanded(
                      child: CupertinoPicker.builder(
                        itemExtent: 40,
                        scrollController: FixedExtentScrollController(initialItem: w.initial),
                        childCount: w.count,
                        onSelectedItemChanged: (i) {
                          picked[n] = i;
                          HapticFeedback.selectionClick();
                        },
                        itemBuilder: (_, i) => Center(child: Text(w.label(i), style: AppText.title)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    ),
  );
}
