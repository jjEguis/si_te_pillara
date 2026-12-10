import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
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
  setUpAll(() async {
    for (final (family, path) in [
      ('Playfair Display', 'assets/fonts/PlayfairDisplay.ttf'),
      ('Manrope', 'assets/fonts/Manrope.ttf'),
      (
        'MaterialIcons',
        '/tmp/pillara-romantic-sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ),
    ]) {
      final bytes = ByteData.sublistView(await File(path).readAsBytes());
      await (FontLoader(family)..addFont(Future.value(bytes))).load();
    }
  });
  for (final linked in [true, false]) {
    testWidgets('Pareja shows the profiles and relevant actions ($linked)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final capture = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: pillaraTheme(),
          debugShowCheckedModeBanner: false,
          home: RepaintBoundary(
            key: capture,
            child: Scaffold(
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
      final tree =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await tree.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final state = linked ? 'vinculada' : 'sin-vinculo';
        await File('/tmp/pillara-redesign-review/pareja-$state-390x844.png')
            .writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
