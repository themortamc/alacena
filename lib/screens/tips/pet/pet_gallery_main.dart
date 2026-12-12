// Entrypoint de DESARROLLO:
//   flutter run -t lib/screens/tips/pet/pet_gallery_main.dart
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart';
import 'package:alacena/screens/tips/pet/widgets/pet_view.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const PetGalleryApp());

const Map<PetMood, String> _kMoodLabels = {
  PetMood.marchito: 'Marchito',
  PetMood.decaido: 'Decaído',
  PetMood.normal: 'Normal',
  PetMood.feliz: 'Feliz',
  PetMood.radiante: 'Radiante',
};

class PetGalleryApp extends StatefulWidget {
  const PetGalleryApp({super.key});

  @override
  State<PetGalleryApp> createState() => _PetGalleryAppState();
}

class _PetGalleryAppState extends State<PetGalleryApp> {
  bool _dark = false;
  bool _equipAll = false;
  double _vitality = 60;
  int _tick = 0;

  late final Map<AccessorySlot, String> _everything = _buildEverything();

  /// Primer accesorio del catálogo para cada ranura.
  static Map<AccessorySlot, String> _buildEverything() {
    final m = <AccessorySlot, String>{};
    for (final acc in kAccessoryCatalog) {
      m.putIfAbsent(acc.slot, () => acc.id);
    }
    return m;
  }

  /// Vitalidad representativa de un ánimo: la mediana de su rango según
  /// moodFor, sin suponer los umbrales.
  static int _sampleVitality(PetMood mood) {
    final values = [
      for (var v = 0; v <= 100; v++)
        if (moodFor(v) == mood) v,
    ];
    if (values.isEmpty) {
      return 50;
    }
    return values[values.length ~/ 2];
  }

  // Sincroniza el modo de ThemeData con los getters dinámicos de AppColors.
  void _setDark(bool v) {
    setState(() {
      _dark = v;
      AppColors.dark = v;
    });
  }

  @override
  Widget build(BuildContext context) {
    final equipped = _equipAll ? _everything : const <AccessorySlot, String>{};
    final vitality = _vitality.round();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.build(),
      darkTheme: AppTheme.build(),
      home: Builder(
        builder: (context) {
          final text = Theme.of(context).textTheme;
          final divider = Theme.of(context).dividerColor;
          return Scaffold(
            appBar: AppBar(title: const Text('Brote · galería')),
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Los 5 ánimos', style: text.titleMedium),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final mood in PetMood.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: divider),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                children: [
                                  PetView(
                                    vitality: _sampleVitality(mood),
                                    equipped: equipped,
                                    size: 150,
                                    celebrateTick: _tick,
                                  ),
                                  Text(
                                    _kMoodLabels[mood] ?? '',
                                    style: text.labelLarge,
                                  ),
                                  Text(
                                    'vitalidad ${_sampleVitality(mood)}',
                                    style: text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text('Vitalidad continua', style: text.titleMedium),
                Center(
                  child: PetView(
                    vitality: vitality,
                    equipped: equipped,
                    size: 240,
                    celebrateTick: _tick,
                  ),
                ),
                Slider(
                  value: _vitality,
                  min: 0,
                  max: 100,
                  divisions: 100,
                  label: '$vitality',
                  onChanged: (v) => setState(() => _vitality = v),
                ),
                Center(
                  child: Text(
                    'Vitalidad $vitality · ${_kMoodLabels[moodFor(vitality)] ?? ''}',
                    style: text.bodyMedium,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Modo oscuro'),
                  value: _dark,
                  onChanged: _setDark,
                ),
                SwitchListTile(
                  title: const Text('Equipar todo'),
                  subtitle: const Text('Prueba los accesorios de Brote'),
                  value: _equipAll,
                  onChanged: (v) => setState(() => _equipAll = v),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: () => setState(() => _tick++),
                    child: const Text('Celebrar'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
