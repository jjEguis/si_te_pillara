import 'package:flutter_test/flutter_test.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/monetization/data/premium_catalog.dart';
import 'package:si_te_pillara/features/monetization/domain/premium_categories.dart';

void main() {
  test('premium categories expose their daily preview', () {
    expect(CategoryId.trick.requiresPremium, isTrue);
    expect(CategoryId.trick.dailyPreview, 4);
    expect(CategoryId.unfiltered.requiresPremium, isTrue);
    expect(CategoryId.unfiltered.dailyPreview, 3);
    expect(CategoryId.history.requiresPremium, isFalse);
    expect(CategoryId.connection.dailyPreview, 0);
  });

  test('parses the API catalog payload', () {
    final questions = parseCatalogQuestions({
      'category': {'slug': 'trick', 'premium': true},
      'preview': true,
      'questions': [
        {'id': 'q1', 'type': 'open', 'prompt': '¿Abierta?'},
        {
          'id': 'q2',
          'type': 'multiple',
          'prompt': '¿Múltiple?',
          'predictionPrompt': '¿Qué diría {partnerName}?',
          'options': [
            {'id': 'o1', 'label': '❤️ Una'},
            {'id': 'o2', 'label': '🧭 Otra'},
          ],
        },
      ],
    });
    expect(questions, hasLength(2));
    expect(questions.first, isA<OpenQuestion>());
    final multiple = questions.last as MultipleChoiceQuestion;
    expect(multiple.predictionPrompt, '¿Qué diría {partnerName}?');
    expect(multiple.options.map((option) => option.id), ['o1', 'o2']);
  });
}
