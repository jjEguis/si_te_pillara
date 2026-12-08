import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/data/local_game_history.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stores completed match totals and names without answers', () async {
    SharedPreferences.setMockInitialValues({});
    const history = LocalGameHistory();
    final game = LocalGame(
      first: 'Ana',
      second: 'Luis',
      mode: GameMode.casual,
      categoryTitle: 'Nuestra historia',
      questionKind: QuestionKind.open,
      questions: [const OpenQuestion(id: 'test', prompt: 'Una pregunta')],
    );
    final rematch = game.rematch();
    expect(rematch.categoryTitle, 'Nuestra historia');
    expect(rematch.questionKind, QuestionKind.open);
    expect(await history.remember(game), isFalse);
    for (final value in [
      'Respuesta privada',
      'Otra respuesta privada',
      'Predicción privada',
      'Otra predicción privada',
    ]) {
      expect(game.submit(value), isTrue);
      game.acceptHandoff();
    }
    expect(
      await history.remember(game, finishedAt: DateTime.utc(2026, 1, 1)),
      isTrue,
    );
    final saved = (await history.read()).single;
    expect(saved.rounds, 1);
    expect(saved.mode, GameMode.casual);
    expect(saved.finishedAt, DateTime.utc(2026, 1, 1));
    expect(saved.toJson(), isNot(contains('privada')));
    expect(saved.firstName, 'Ana');
    expect(saved.secondName, 'Luis');
    expect(saved.categoryTitle, 'Nuestra historia');
    expect(saved.questionKind, QuestionKind.open);
  });

  test('reads older summaries without player names', () {
    final saved = MatchSummary.fromJson(
      '{"finishedAt":"2026-01-01T00:00:00Z","mode":"casual",'
      '"firstScore":0,"secondScore":0,"rounds":1,"skipped":0}',
    );
    expect(saved, isNotNull);
    expect(saved!.rounds, 1);
    expect(saved.firstName, isNull);
    expect(saved.secondName, isNull);
    expect(saved.categoryTitle, isNull);
    expect(saved.questionKind, isNull);
  });
}
