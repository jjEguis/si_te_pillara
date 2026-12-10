import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/online/data/online.dart';
import 'package:si_te_pillara/features/online/presentation/online_game_page.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _PredictRepository extends OnlineRepository {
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
    'status': 'ACTIVE',
    'version': 1,
    'phase': 'PREDICT',
    'ownProgress': 0,
    'partnerProgress': 10,
    'phaseTotal': 10,
    'questionCount': 10,
    'players': [
      {'userId': 'ana', 'displayName': 'Ana', 'score': 0},
      {'userId': 'luis', 'displayName': 'Luis', 'score': 0},
    ],
  });

  @override
  Future<WebSocketChannel> subscribe() async =>
      throw const OnlineError('CONNECTION', 'WebSocket no disponible');
}

void main() {
  testWidgets('online predict phase introduces the guess once', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: OnlineGamePage(
          repository: _PredictRepository(),
          id: 'game',
          onBack: () {},
          onRematch: (_) {},
          onRoulette: (_) {},
          onStatistics: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ahora adivina qué respondió Luis'), findsOneWidget);
    expect(
      find.text('Hora de descubrir qué tan conectados están.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Vamos a adivinar'));
    await tester.pumpAndSettle();
    expect(find.text('Ahora adivina qué respondió Luis'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
