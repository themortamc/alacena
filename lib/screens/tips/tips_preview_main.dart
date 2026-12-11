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
        theme: AppTheme.light,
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

  late final AlacenaAnalysisResult _pantry =
      AlacenaAnalysisResult.mock(mode: ScanMode.pantry);
  late final AlacenaAnalysisResult _meal =
      AlacenaAnalysisResult.mock(mode: ScanMode.meal);

  AlacenaAnalysisResult? get _result => switch (_selection) {
        1 => _pantry,
        2 => _meal,
        _ => null,
      };

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Sin datos')),
                      ButtonSegment(value: 1, label: Text('Alacena')),
                      ButtonSegment(value: 2, label: Text('Plato')),
                    ],
                    selected: {_selection},
                    onSelectionChanged: (values) =>
                        setState(() => _selection = values.first),
                  ),
                ),
              ),
              Expanded(
                child: TipsScreen(
                  key: const ValueKey('tips'),
                  result: _result,
                ),
              ),
            ],
          ),
        ),
      );
}
