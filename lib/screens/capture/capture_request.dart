import 'package:flutter/foundation.dart';

import '../../services/services.dart';

/// Valores por defecto del formulario: se puede analizar sin tocar nada.
abstract final class CaptureDefaults {
  static const int people = 2;
  static const int minPeople = 1;
  static const int maxPeople = 12;

  static const String currency = 'MXN';
  static const List<String> currencies = ['MXN', 'ARS'];

  /// Presupuesto semanal sugerido según la moneda.
  static const Map<String, double> weeklyBudget = {'MXN': 500, 'ARS': 60000};

  static const List<String> goals = [
    'Comer sano',
    'Bajar de peso',
    'Ganar músculo',
    'Ahorrar',
  ];

  static const List<String> restrictions = [
    'Vegetariano',
    'Sin gluten',
    'Sin lactosa',
  ];
}

/// Todo lo que el usuario cargó en la pantalla de captura.
@immutable
class CaptureRequest {
  const CaptureRequest({
    required this.mode,
    this.imageBytes,
    this.notes = '',
    this.hiddenNotes = '',
    this.people = CaptureDefaults.people,
    this.weeklyBudget = 500,
    this.currency = CaptureDefaults.currency,
    this.goal = 'Comer sano',
    this.restrictions = const [],
  });

  final ScanMode mode;
  final Uint8List? imageBytes;

  /// Lo que escribió el usuario.
  final String notes;

  /// Contexto para la IA que el usuario no escribió (por ejemplo "es un
  /// ticket" o los ingredientes que evita según su Perfil). No cuenta como
  /// entrada: sin foto ni nota igual no se puede analizar.
  final String hiddenNotes;

  final int people;
  final double weeklyBudget;
  final String currency;
  final String goal;
  final List<String> restrictions;

  /// Lo mismo con [extra] sumado a lo que ya había escrito el usuario.
  CaptureRequest withDetail(String extra) => CaptureRequest(
        mode: mode,
        imageBytes: imageBytes,
        notes: [notes.trim(), extra.trim()].where((n) => n.isNotEmpty).join('. '),
        hiddenNotes: hiddenNotes,
        people: people,
        weeklyBudget: weeklyBudget,
        currency: currency,
        goal: goal,
        restrictions: restrictions,
      );

  /// Hace falta una foto **o** una nota para analizar.
  bool get hasInput => imageBytes != null || notes.trim().isNotEmpty;

  /// Nota final que recibe la IA: la del usuario más el contexto oculto.
  String get promptNotes =>
      [notes.trim(), hiddenNotes.trim()].where((n) => n.isNotEmpty).join('\n');

  /// Llama al servicio de mort4mc según el modo elegido.
  Future<AlacenaAnalysisResult> run(AiOrchestratorService ai) {
    return switch (mode) {
      ScanMode.pantry => ai.analyzePantry(
        imageBytes: imageBytes,
        notes: promptNotes,
        people: people,
        weeklyBudget: weeklyBudget,
        currency: currency,
        goal: goal,
        restrictions: restrictions,
      ),
      ScanMode.meal => ai.analyzeMealPlate(
        imageBytes: imageBytes,
        notes: promptNotes,
      ),
    };
  }
}
