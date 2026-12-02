import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/data/local_game_history.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('stores completed match totals without names or answers', () async {
    SharedPreferences.setMockInitialValues({});
    const history = LocalGameHistory();
    final game = LocalGame(
      first: 'Ana',
      second: 'Luis',
      mode: GameMode.casual,
      questions: [const OpenQuestion(id: 'test', prompt: 'Una pregunta')],
    );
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
    expect(saved.toJson(), isNot(contains('Ana')));
  });
}
