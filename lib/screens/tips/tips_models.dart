enum TipCategory { aprovechar, conservar, reutilizar }

enum TipUrgency { alta, media, baja }

enum RingKind { aprovechados, meta, ahorro }

class TipItem {
  const TipItem({
    required this.id,
    required this.title,
    this.detail = '',
    required this.category,
    this.urgency = TipUrgency.baja,
    this.done = false,
  });

  final String id;
  final String title;
  final String detail;
  final TipCategory category;
  final TipUrgency urgency;
  final bool done;

  TipItem copyWith({bool? done}) => TipItem(
    id: id,
    title: title,
    detail: detail,
    category: category,
    urgency: urgency,
    done: done ?? this.done,
  );
}

class RingMetric {
  const RingMetric({
    required this.kind,
    required this.label,
    required this.progress,
    required this.valueText,
    required this.caption,
  });

  final RingKind kind;
  final String label;
  final double progress;
  final String valueText;
  final String caption;
}

class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.target,
    this.progress = 0,
    this.streak = 0,
    this.doneToday = false,
  });

  final String id;
  final String title;
  final String description;
  final int target;
  final int progress;
  final int streak;
  final bool doneToday;

  bool get completed => progress >= target;
  double get fraction =>
      target <= 0 ? 0 : (progress / target).clamp(0.0, 1.0);

  Challenge copyWith({int? progress, int? streak, bool? doneToday}) =>
      Challenge(
        id: id,
        title: title,
        description: description,
        target: target,
        progress: progress ?? this.progress,
        streak: streak ?? this.streak,
        doneToday: doneToday ?? this.doneToday,
      );
}

class TipsSummary {
  const TipsSummary({
    required this.headline,
    required this.rings,
    required this.tips,
  });

  final String headline;
  final List<RingMetric> rings;
  final List<TipItem> tips;

  TipsSummary copyWith({List<TipItem>? tips}) => TipsSummary(
    headline: headline,
    rings: rings,
    tips: tips ?? this.tips,
  );
}
