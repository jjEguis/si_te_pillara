import 'package:flutter_test/flutter_test.dart';
import 'package:si_te_pillara/features/catalog/data/asset_catalog_repository.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';

const choice = MultipleChoiceQuestion(
  id: 'choice',
  prompt: '¿Color favorito?',
  options: [
    QuestionOption(id: 'pink', label: 'Rosa'),
    QuestionOption(id: 'purple', label: 'Morado'),
  ],
);
const open = OpenQuestion(id: 'open', prompt: '¿Tu recuerdo favorito?');

LocalGame start(List<CatalogQuestion> questions) => LocalGame(
  first: 'Ana',
  second: 'Luis',
  mode: GameMode.competitive,
  questions: questions,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each category supports ten rounds in every format', () async {
    final repo = AssetCatalogRepository();
    for (final category in await repo.loadCategories()) {
      final questions = await repo.loadQuestions(category.id);
      for (final kind in QuestionKind.values) {
        final selected = selectQuestions(questions, kind, 10);
        expect(selected, hasLength(10));
        expect(selected.map((question) => question.id).toSet(), hasLength(10));
        if (kind == QuestionKind.mixed) {
          expect(selected.whereType<OpenQuestion>(), isNotEmpty);
          expect(selected.whereType<MultipleChoiceQuestion>(), isNotEmpty);
        }
      }
    }
    expect(selectQuestions([choice], QuestionKind.mixed, 10), isEmpty);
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

  test('an omitted question removes both players’ opportunities', () {
    final game = start([choice, open]);
    expect(game.submit('pink'), isTrue);
    game.skip();
    game.acceptHandoff();
    expect(game.question, choice);
    expect(game.submit('purple'), isTrue);
    game.acceptHandoff();
    expect(game.question, choice);
    expect(game.submit('purple'), isTrue);
    game.acceptHandoff();
    game.skip();
    expect(game.stage, TurnStage.completed);
    expect(game.opportunities, 0);
    expect(game.skipped, 2);
    expect([game.score(0), game.score(1)], [0, 0]);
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
