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

LocalGame start(
  List<CatalogQuestion> questions, {
  GameMode mode = GameMode.competitive,
}) => LocalGame(first: 'Ana', second: 'Luis', mode: mode, questions: questions);

void respond(LocalGame game, String answer, String guess) {
  expect(game.submit(answer), isTrue);
  game.acceptHandoff();
  expect(game.submit(guess), isTrue);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'both formats and mixed games support every round count in every category',
    () async {
      final repo = AssetCatalogRepository();
      for (final category in await repo.loadCategories()) {
        final questions = await repo.loadQuestions(category.id);
        for (final kind in QuestionKind.values) {
          for (final count in roundCounts) {
            final selected = selectQuestions(questions, kind, count);
            expect(selected, hasLength(count));
            expect(
              selected.map((question) => question.id).toSet(),
              hasLength(count),
            );
            if (kind == QuestionKind.mixed) {
              expect(selected.whereType<OpenQuestion>(), isNotEmpty);
              expect(selected.whereType<MultipleChoiceQuestion>(), isNotEmpty);
            }
          }
        }
      }
      expect(selectQuestions([choice], QuestionKind.mixed, 5), isEmpty);
    },
  );

  test('handoff hides question and answer until both players confirm', () {
    final game = start([choice]);
    expect(game.submit('invalid'), isFalse);
    expect(game.submit('pink'), isTrue);
    expect(game.stage, TurnStage.handoff);
    expect(game.question, isNull);
    expect(game.reveal, isNull);
    expect(game.submit('pink'), isFalse);
    game.acceptHandoff();
    expect(game.reveal, isNull);
    expect(game.submit('pink'), isTrue);
    expect(game.reveal, (answer: 'Rosa', guess: 'Rosa', correct: true));
    game.advance();
    respond(game, 'pink', 'pink');
    game.advance();
    expect(game.stage, TurnStage.completed);
    expect(game.reveal, isNull);
    expect(game.opportunities, 1);
    expect([game.score(0), game.score(1)], [1, 1]);
  });

  test(
    'skip in the mirror turn removes the first point and both opportunities',
    () {
      final game = start([choice, open]);
      respond(game, 'pink', 'pink');
      game.advance();
      expect(game.score(1), 1);
      game.skip();
      expect(game.score(1), 0);
      expect(game.opportunities, 0);
      expect(game.skipped, 1);
      expect(game.round, 2);
      game.skip();
      expect(game.stage, TurnStage.completed);
      expect(game.opportunities, 0);
      expect(game.skipped, 2);
    },
  );

  test('only the first judgment of an open competitive turn is applied', () {
    final game = start([open]);
    respond(game, 'La playa', 'El bosque');
    game.advance();
    expect(game.stage, TurnStage.reveal);
    game.judge(false);
    game.judge(true);
    expect(game.reveal!.correct, isFalse);
    game.advance();
    respond(game, 'Un paseo', 'Caminar');
    game.judge(true);
    game.advance();
    expect([game.score(0), game.score(1)], [1, 0]);
    expect(game.stage, TurnStage.completed);
  });

  test(
    'casual turns do not score or require judgment; abandon clears reveal',
    () {
      final game = start([open], mode: GameMode.casual);
      respond(game, 'Ver una película', 'Dormir');
      game.judge(true);
      expect(game.reveal!.correct, isNull);
      game.advance();
      expect([game.score(0), game.score(1)], [0, 0]);
      expect(game.submit('Respuesta privada'), isTrue);
      game.abandon();
      expect(game.stage, TurnStage.abandoned);
      expect(game.reveal, isNull);
      expect(game.question, isNull);
      expect(game.submit('Otra respuesta'), isFalse);
    },
  );
}
