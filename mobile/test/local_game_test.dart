import 'package:flutter_test/flutter_test.dart';
import 'package:si_te_pillara/features/catalog/data/asset_catalog_repository.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';
import 'package:si_te_pillara/features/monetization/domain/premium_categories.dart';

const choice = MultipleChoiceQuestion(
  id: 'choice',
  prompt: '¿Color favorito?',
  options: [
    QuestionOption(id: 'pink', label: 'Rosa'),
    QuestionOption(id: 'purple', label: 'Morado'),
  ],
);
const open = OpenQuestion(id: 'open', prompt: '¿Tu recuerdo favorito?');

const named = MultipleChoiceQuestion(
  id: 'named',
  prompt: '¿Le regalarías algo a {partnerName}?',
  predictionPrompt: '¿Le regalaría {partnerName} algo?',
  options: [QuestionOption(id: 'gift', label: 'Sí, a {otherPlayerName}')],
);

LocalGame start(List<CatalogQuestion> questions) => LocalGame(
  first: 'Ana',
  second: 'Luis',
  mode: GameMode.competitive,
  questions: questions,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the official catalog supports ten multiple-choice rounds', () async {
    final repo = AssetCatalogRepository();
    const counts = {
      CategoryId.history: 19,
      CategoryId.knowledge: 60,
      CategoryId.future: 60,
      CategoryId.connection: 50,
    };
    final categories = await repo.loadCategories();
    expect(categories.map((category) => category.id), CategoryId.values);
    for (final category in categories.where(
      (category) => counts.containsKey(category.id),
    )) {
      final questions = await repo.loadQuestions(category.id);
      expect(questions, hasLength(counts[category.id]));
      expect(questions.whereType<OpenQuestion>(), isEmpty);
      final selected = selectQuestions(questions, QuestionKind.multiple, 10);
      expect(selected.map((question) => question.id).toSet(), hasLength(10));
    }
    // Las categorías premium no viajan en la app: se piden a la API.
    expect(CategoryId.values.where((id) => id.requiresPremium), {
      CategoryId.trick,
      CategoryId.unfiltered,
    });
    expect(selectQuestions([choice], QuestionKind.mixed, 10), isEmpty);
  });

  test(
    'official wording follows the respondent without changing option IDs',
    () async {
      final repo = AssetCatalogRepository();
      final question = (await repo.loadQuestions(CategoryId.history))
          .whereType<MultipleChoiceQuestion>()
          .singleWhere((question) => question.id == 'nh_002');
      final game = start([question]);

      expect(game.prompt, '¿Quién dio el primer paso?');
      expect(question.options.map(game.optionLabel).take(2), [
        '💌 Luis',
        '🙈 Ana',
      ]);
      final pick = question.options.first.id;
      expect(game.submit(pick), isTrue);
      game.acceptHandoff();
      expect(game.optionLabel(question.options.first), '💌 Ana');
      expect(game.submit(pick), isTrue);

      game.acceptHandoff();
      expect(game.prompt, '¿Quién cree Luis que dio el primer paso?');
      expect(game.optionLabel(question.options.first), '💌 Ana');
      expect(game.submit(pick), isTrue);
      game.acceptHandoff();
      expect(game.prompt, '¿Quién cree Ana que dio el primer paso?');
      expect(game.optionLabel(question.options.first), '💌 Luis');
      expect(game.submit(pick), isTrue);

      expect(game.results.single.first.answer, '💌 Luis');
      expect(game.results.single.second.answer, '💌 Ana');
      expect([game.score(0), game.score(1)], [1, 1]);
    },
  );

  test('results render the round prompt without placeholders', () {
    final game = start([named]);
    for (var round = 0; round < 4; round++) {
      expect(game.submit('gift'), isTrue);
      if (round < 3) game.acceptHandoff();
    }
    expect(game.results.single.prompt, '¿Le regalarías algo a tu pareja?');
  });

  test('partnerName names the other player, never the reader', () {
    final game = start([named]);

    expect(game.prompt, '¿Le regalarías algo a Luis?');
    expect(game.optionLabel(named.options.first), 'Sí, a Luis');
    expect(game.submit('gift'), isTrue);

    game.acceptHandoff();
    expect(game.prompt, '¿Le regalarías algo a Ana?');
    expect(game.optionLabel(named.options.first), 'Sí, a Ana');
    expect(game.submit('gift'), isTrue);

    game.acceptHandoff();
    expect(game.prompt, '¿Le regalaría Luis algo?');
    expect(game.submit('gift'), isTrue);

    game.acceptHandoff();
    expect(game.prompt, '¿Le regalaría Ana algo?');
  });

  test('each player completes a block of ten before passing the phone', () {
    final game = start(List.filled(10, choice));
    expect(game.submit('invalid'), isFalse);

    for (var block = 0; block < 4; block++) {
      final stage = block < 2 ? TurnStage.answer : TurnStage.guess;
      final actor = block.isEven ? 'Ana' : 'Luis';
      for (var round = 1; round <= 10; round++) {
        expect(game.stage, stage);
        expect(game.round, round);
        expect(
          stage == TurnStage.answer ? game.subject : game.predictor,
          actor,
        );
        expect(game.reveal, isNull);
        expect(game.results, isEmpty);
        expect(game.submit(block == 3 ? 'purple' : 'pink'), isTrue);
      }

      if (block < 3) {
        expect(game.stage, TurnStage.handoff);
        expect(game.question, isNull);
        expect(game.submit('pink'), isFalse);
        game.acceptHandoff();
      }
    }

    expect(game.stage, TurnStage.completed);
    expect(game.opportunities, 10);
    expect([game.score(0), game.score(1)], [10, 0]);
    expect(game.results, hasLength(10));
    expect(game.results.first.first.guess, 'Morado');
    expect(game.results.first.second.guess, 'Rosa');
  });

  test('open answers are reviewed only after both prediction blocks', () {
    final game = start([open]);
    final inputs = ['La playa', 'Un paseo', 'Caminar', 'El bosque'];
    for (var i = 0; i < inputs.length; i++) {
      expect(game.reveal, isNull);
      expect(game.submit(inputs[i]), isTrue);
      expect(game.stage, TurnStage.handoff);
      game.acceptHandoff();
    }
    expect(game.stage, TurnStage.reveal);
    expect(game.subject, 'Ana');
    expect(game.reveal, (
      answer: 'La playa',
      guess: 'El bosque',
      correct: null,
    ));
    game.judge(false);
    game.judge(true);
    expect(game.reveal!.correct, isFalse);
    game.advance();
    expect(game.stage, TurnStage.handoff);
    expect(game.reveal, isNull);
    game.acceptHandoff();
    expect(game.subject, 'Luis');
    expect(game.reveal, (answer: 'Un paseo', guess: 'Caminar', correct: null));
    game.judge(true);
    game.advance();
    expect(game.stage, TurnStage.completed);
    expect([game.score(0), game.score(1)], [1, 0]);
  });

  test('abandoning prevents additional submissions and hides game content', () {
    final game = start([open]);
    expect(game.submit('Respuesta privada'), isTrue);
    game.abandon();
    expect(game.stage, TurnStage.abandoned);
    expect(game.reveal, isNull);
    expect(game.question, isNull);
    expect(game.submit('Otra respuesta'), isFalse);
  });
}
