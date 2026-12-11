import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/online/data/online.dart';
import 'package:si_te_pillara/features/online/presentation/online_pair_page.dart';
import 'package:si_te_pillara/features/online/presentation/profile_avatar.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class _Account extends OnlineRepository {
  _Account({required this.linked});

  final bool linked;

  @override
  Future<OnlineProfile> profile() async =>
      (id: 'one', name: 'Ana', hasAvatar: false, hasUploadedAvatar: false);

  @override
  Future<PartnerProfile?> partner() async =>
      linked ? (id: 'two', name: 'Luis', hasAvatar: false) : null;

  @override
  Future<({List<OnlineGame> games, String? next})> list({
    bool history = false,
    String? cursor,
    int? limit,
  }) async => (games: <OnlineGame>[], next: null);

  @override
  Future<WebSocketChannel> subscribe() async =>
      throw const OnlineError('CONNECTION', 'WebSocket no disponible');
}

void main() {
  for (final linked in [true, false]) {
    testWidgets('Pareja shows the profiles and relevant actions ($linked)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: pillaraTheme(),
          home: Scaffold(
            body: OnlinePairPage(
              repository: _Account(linked: linked),
              onLogin: () {},
              onRegister: () {},
              onGame: (_) {},
              onPlay: () {},
              onHistory: () {},
              onBack: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsOneWidget);
      expect(find.byType(ProfileAvatar), findsNWidgets(linked ? 2 : 1));
      expect(find.text('Luis'), linked ? findsOneWidget : findsNothing);
      expect(
        find.text('Nueva partida en línea'),
        linked ? findsOneWidget : findsNothing,
      );
      expect(
        find.text('Generar código'),
        linked ? findsNothing : findsOneWidget,
      );
      expect(find.text('Añadir foto'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
