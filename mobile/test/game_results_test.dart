import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';
import 'package:si_te_pillara/features/game/presentation/game_results_page.dart';
import 'package:si_te_pillara/features/game/presentation/game_scoreboard.dart';
import 'package:si_te_pillara/features/online/data/online.dart';
import 'package:si_te_pillara/features/online/presentation/online_game_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'Playfair Display',
    )..addFont(rootBundle.load('assets/fonts/PlayfairDisplay.ttf'))).load();
  });

  testWidgets('hit rate uses both players and only valid opportunities', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: const GameScoreboard(
          players: [(name: 'Ana María', score: 3), (name: 'Luis', score: 2)],
          competitive: true,
          opportunities: 4,
          winner: 0,
          animate: false,
        ),
      ),
    );

    expect(find.text('Aciertos en la partida'), findsOneWidget);
    expect(find.text('63 %'), findsOneWidget);
    expect(find.text('3 / 4'), findsOneWidget);
    expect(find.text('2 / 4'), findsOneWidget);
    expect(find.text('AM'), findsOneWidget);
    expect(find.text('L'), findsOneWidget);
  });

  testWidgets('all rounds skipped keeps the names and omits the hit rate', (
    tester,
  ) async {
    final game = LocalGame(
      first: 'Ana María Valentina Rodríguez',
      second: 'Luis Fernando Alejandro González',
      mode: GameMode.competitive,
      categoryTitle: 'Nuestra historia',
      questions: const [OpenQuestion(id: 'one', prompt: 'Primera pregunta')],
    )..skip();
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var rematches = 0;
    var history = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: GameResultsPage(
          game: game,
          onExit: () {},
          onRematch: () => rematches++,
          onStatistics: () => history++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Nuestra historia'), findsOneWidget);
    expect(tester.getSize(find.text('Resultados')).height, lessThan(70));
    expect(find.text('Sin resultado competitivo'), findsOneWidget);
    expect(find.text('0 rondas jugadas · 1 omitida'), findsOneWidget);
    expect(find.text(game.first), findsOneWidget);
    expect(find.text(game.second), findsOneWidget);
    expect(find.text('Aciertos en la partida'), findsNothing);
    expect(find.text('Ver detalle'), findsNothing);
    await tester.tap(find.text('Jugar de nuevo'));
    await tester.tap(find.text('Ver estadísticas'));
    expect(rematches, 1);
    expect(history, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('open online detail disappears when access expires', (
    tester,
  ) async {
    final repository = _CompletedGameRepository(
      completedAt: DateTime.now().subtract(
        const Duration(hours: 23, minutes: 59),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: OnlineGamePage(
          repository: repository,
          id: 'game',
          onBack: () {},
          onRematch: (_) {},
          onRoulette: (_) {},
          onStatistics: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('33 %'), findsOneWidget);
    expect(find.text('Tú'), findsOneWidget);
    final detail = find.text('Ver detalle');
    await tester.ensureVisible(detail);
    await tester.tap(detail);
    await tester.pumpAndSettle();
    expect(find.text('Primera pregunta'), findsOneWidget);

    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();
    expect(detail, findsNothing);
    expect(find.text('Primera pregunta'), findsNothing);
    expect(find.text('2 / 3'), findsOneWidget);
  });
}

class _CompletedGameRepository extends OnlineRepository {
  _CompletedGameRepository({required this.completedAt});

  final DateTime completedAt;

  @override
  Future<OnlineProfile> profile() async =>
      (id: 'ana', name: 'Ana', hasAvatar: false, hasUploadedAvatar: false);

  @override
  Future<OnlineGame> get(String id) async => OnlineGame({
    'gameId': id,
    'categoryId': 'history',
    'categoryTitle': 'Nuestra historia',
    'mode': 'competitive',
    'questionType': 'multiple',
    'createdBy': 'ana',
    'status': 'COMPLETED',
    'version': 7,
    'phase': 'RESULTS',
    'completedAt': completedAt.toUtc().toIso8601String(),
    'questionCount': 10,
    'playedRounds': 3,
    'skippedRounds': 7,
    'winnerId': 'ana',
    'players': [
      {'userId': 'ana', 'displayName': 'Ana', 'score': 2},
      {'userId': 'luis', 'displayName': 'Luis', 'score': 0},
    ],
    'details': [
      {
        'ordinal': 0,
        'prompt': 'Primera pregunta',
        'subjectId': 'luis',
        'predictorId': 'ana',
        'answer': 'Pasear',
        'prediction': 'Pasear',
        'accepted': true,
      },
    ],
  });
}
