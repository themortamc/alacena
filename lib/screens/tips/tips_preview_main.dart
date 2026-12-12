import 'package:alacena/screens/tips/pet/pet_controller.dart';
import 'package:alacena/screens/tips/pet/pet_models.dart';
import 'package:alacena/screens/tips/pet/pet_rules.dart';
import 'package:alacena/screens/tips/pet/pet_store.dart';
import 'package:alacena/screens/tips/tips.dart';
import 'package:alacena/services/services.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() => runApp(const TipsPreviewApp());

class TipsPreviewApp extends StatelessWidget {
  const TipsPreviewApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(),
        home: const TipsPreviewPage(),
      );
}

class TipsPreviewPage extends StatefulWidget {
  const TipsPreviewPage({super.key});

  @override
  State<TipsPreviewPage> createState() => _TipsPreviewPageState();
}

class _TipsPreviewPageState extends State<TipsPreviewPage> {
  int _selection = 0;
  DateTime _day = DateTime.now();
  late final AlacenaAnalysisResult _pantry =
      AlacenaAnalysisResult.mock(mode: ScanMode.pantry);
  late final AlacenaAnalysisResult _meal =
      AlacenaAnalysisResult.mock(mode: ScanMode.meal);
  late PetController _pet;

  AlacenaAnalysisResult? get _result => switch (_selection) {
        1 => _pantry,
        2 => _meal,
        _ => null,
      };

  @override
  void initState() {
    super.initState();
    _pet = _newPet(const PetState());
  }

  PetController _newPet(PetState state) => PetController(
        store: MemoryPetStore(state),
        clock: () => _day,
      )..load();

  void _setMood(int vitality) {
    final old = _pet;
    _pet = _newPet(PetState(
      baseVitality: vitality,
      lastCareDate: dateKey(_day),
    ));
    old.dispose();
    setState(() {});
  }

  void _advanceDay() {
    setState(() => _day = DateTime(_day.year, _day.month, _day.day + 1));
    _pet.refresh();
  }

  void _unlockAll() {
    final old = _pet;
    _pet = _newPet(PetState(
      baseVitality: old.vitality,
      lastCareDate: dateKey(_day),
      unlocked: {for (final accessory in kAccessoryCatalog) accessory.id},
    ));
    old.dispose();
    setState(() {});
  }

  void _restart() {
    final old = _pet;
    _day = DateTime.now();
    _pet = _newPet(PetState(lastCareDate: dateKey(_day)));
    old.dispose();
    setState(() => _selection = 0);
  }

  @override
  void dispose() {
    _pet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Column(
                  children: [
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('Sin datos')),
                        ButtonSegment(value: 1, label: Text('Alacena')),
                        ButtonSegment(value: 2, label: Text('Plato')),
                      ],
                      selected: {_selection},
                      onSelectionChanged: (values) =>
                          setState(() => _selection = values.first),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final value in [10, 30, 50, 70, 95])
                          OutlinedButton(
                            onPressed: () => _setMood(value),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                            ),
                            child: Text('$value'),
                          ),
                        OutlinedButton(
                          onPressed: _advanceDay,
                          child: const Text('+1 día'),
                        ),
                        OutlinedButton(
                          onPressed: _unlockAll,
                          child: const Text('Desbloquear todo'),
                        ),
                        TextButton(
                          onPressed: _restart,
                          child: const Text('Reiniciar'),
                        ),
                      ],
                    ),
                    Text(
                      'Fecha de prueba: ${dateKey(_day)}',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: TipsScreen(
                  key: const ValueKey('tips'),
                  result: _result,
                  animatePet: false,
                  petController: _pet,
                ),
              ),
            ],
          ),
        ),
      );
}
