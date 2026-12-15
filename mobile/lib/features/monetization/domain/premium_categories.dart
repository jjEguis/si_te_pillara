import '../../catalog/domain/catalog.dart';

extension PremiumCategory on CategoryId {
  bool get requiresPremium =>
      this == CategoryId.trick || this == CategoryId.unfiltered;

  /// Preguntas de muestra por día sin el Plan de por vida.
  int get dailyPreview => switch (this) {
    CategoryId.trick => 4,
    CategoryId.unfiltered => 3,
    _ => 0,
  };
}
