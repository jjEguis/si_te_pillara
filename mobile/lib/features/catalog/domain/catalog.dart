enum CategoryId { history, knowledge, trick, future, unfiltered, connection }

enum CategoryFilter {
  all('Todas'),
  popular('Populares'),
  recent('Nuevas');

  const CategoryFilter(this.label);

  final String label;
}

class GameCategory {
  const GameCategory({
    required this.id,
    required this.title,
    required this.description,
    required this.filters,
  });

  final CategoryId id;
  final String title;
  final String description;
  final Set<CategoryFilter> filters;
}

sealed class CatalogQuestion {
  const CatalogQuestion({
    required this.id,
    required this.prompt,
    this.predictionPrompt,
  });

  final String id;
  final String prompt;
  final String? predictionPrompt;
}

final class OpenQuestion extends CatalogQuestion {
  const OpenQuestion({required super.id, required super.prompt});
}

final class MultipleChoiceQuestion extends CatalogQuestion {
  const MultipleChoiceQuestion({
    required super.id,
    required super.prompt,
    super.predictionPrompt,
    required this.options,
  });

  final List<QuestionOption> options;
}

class QuestionOption {
  const QuestionOption({required this.id, required this.label});

  final String id;
  final String label;
}

abstract interface class CatalogRepository {
  Future<List<GameCategory>> loadCategories();

  Future<List<CatalogQuestion>> loadQuestions(CategoryId category);
}

final _playerPlaceholders = RegExp(
  r'\{(partnerName|respondentName|otherPlayerName)\}',
);

String renderQuestionText(
  String template, {
  String respondent = 'quien responde',
  String partner = 'su pareja',
  String otherPlayer = 'su pareja',
}) => template.replaceAllMapped(
  _playerPlaceholders,
  (match) => switch (match[1]) {
    'partnerName' => partner,
    'otherPlayerName' => otherPlayer,
    _ => respondent,
  },
);
