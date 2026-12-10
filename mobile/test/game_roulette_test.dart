import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/catalog/data/asset_catalog_repository.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';
import 'package:si_te_pillara/features/game/presentation/game_setup_page.dart';
import 'package:si_te_pillara/features/online/data/online.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

const _title = 'Categoría confirmada por el servidor';
const _icons = {
  CategoryId.history: PillaraIcons.heartStraight,
  CategoryId.knowledge: PillaraIcons.brain,
  CategoryId.trick: PillaraIcons.fire,
  CategoryId.future: PillaraIcons.moonStars,
  CategoryId.unfiltered: PillaraIcons.eye,
  CategoryId.connection: PillaraIcons.sparkle,
};

OnlineGame _game(CategoryId id) => OnlineGame({
  'gameId': 'remote-game',
  'categoryTitle': _title,
  'categoryId': 'server-${id.name}',
  'mode': 'competitive',
  'questionType': 'multiple',
  'createdBy': 'user-1',
  'status': 'WAITING',
  'questionCount': 10,
  'version': 1,
});

class _Remote extends OnlineRepository {
  final keys = <String>[];
  var response = Completer<OnlineGame>();

  @override
  Future<OnlineProfile> profile() async =>
      (id: 'user-1', name: 'Ana', hasAvatar: false, hasUploadedAvatar: false);

  @override
  Future<PartnerProfile?> partner() async =>
      (id: 'user-2', name: 'Luis', hasAvatar: false);

  @override
  Future<List<({CategoryId id, String title, String serverId})>> categories(
    QuestionKind kind,
  ) async => [
    for (final id in CategoryId.values)
      (id: id, title: id.name, serverId: 'server-${id.name}'),
  ];

  @override
  Future<OnlineGame> create(
    CategoryId? category,
    QuestionKind kind,
    String key,
  ) {
    expect(category, isNull);
    expect(kind, QuestionKind.multiple);
    keys.add(key);
    return response.future;
  }
}

Future<void> _open(
  WidgetTester tester,
  _Remote remote,
  ValueChanged<OnlineGame> onGame, {
  bool noMotion = false,
  bool startRoulette = true,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: pillaraTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: noMotion,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: GameSetupPage(
        repository: AssetCatalogRepository(),
        online: remote,
        startOnline: true,
        startRoulette: startRoulette,
        onBack: () {},
        onPair: () {},
        onStart: (_) {},
        onRemote: onGame,
      ),
    ),
  );
  await tester.pump();
}

void main() {
  for (final (id, icon) in _icons.entries.map((e) => (e.key, e.value))) {
    testWidgets('lands on the sector for the server ID of ${id.name}', (
      tester,
    ) async {
      final remote = _Remote();
      final games = <OnlineGame>[];
      await _open(tester, remote, games.add);

      await tester.tap(find.text('Girar ruleta'));
      remote.response.complete(_game(id));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump();

      final hub = tester.getCenter(find.byIcon(PillaraIcons.heart));
      final winner = tester.getCenter(find.byIcon(icon));
      expect(winner.dx, closeTo(hub.dx, .01));
      expect(winner.dy, lessThan(hub.dy));
      expect(find.text(_title), findsOneWidget);
      expect(games, isEmpty);
      await tester.pump(const Duration(milliseconds: 450));
      expect(games.single.id, 'remote-game');
    });
  }

  testWidgets('double tap and retry use one creation key', (tester) async {
    final remote = _Remote();
    final games = <OnlineGame>[];
    await _open(tester, remote, games.add, noMotion: true);

    await tester.tap(find.text('Girar ruleta'));
    await tester.tap(find.text('Girar ruleta'));
    expect(remote.keys, hasLength(1));
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Preparando partida…'), findsOneWidget);
    expect(games, isEmpty);
    remote.response.completeError(const OnlineError('CONNECTION', 'Sin red'));
    await tester.pump();
    expect(find.text('Sin red'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pump();
    await tester.ensureVisible(find.text('Girar la ruleta'));
    await tester.tap(find.text('Girar la ruleta'));
    await tester.pump();

    remote.response = Completer<OnlineGame>();
    await tester.tap(find.text('Girar ruleta'));
    expect(remote.keys, hasLength(2));
    expect(remote.keys.toSet(), hasLength(1));
    remote.response.complete(_game(CategoryId.trick));
    await tester.pump();
    expect(games.single.id, 'remote-game');
  });

  testWidgets('reduced motion opens the selected game without waiting', (
    tester,
  ) async {
    final remote = _Remote();
    final games = <OnlineGame>[];
    await _open(tester, remote, games.add, noMotion: true);

    await tester.tap(find.text('Girar ruleta'));
    remote.response.complete(_game(CategoryId.future));
    await tester.pump();

    expect(games.single.categoryId, 'server-future');
    expect(find.text(_title), findsOneWidget);
  });

  testWidgets('local roulette picks a category and returns to the setup', (
    tester,
  ) async {
    final started = <LocalGame>[];
    final categories = await AssetCatalogRepository().loadCategories();
    final titles = {for (final category in categories) category.title};
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: GameSetupPage(
          repository: AssetCatalogRepository(),
          online: _Remote(),
          onBack: () {},
          onPair: () {},
          onStart: started.add,
          onRemote: (_) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Girar la ruleta'));
    await tester.tap(find.text('Girar la ruleta'));
    await tester.pumpAndSettle();
    expect(find.text('Ruleta de categorías'), findsOneWidget);

    await tester.ensureVisible(find.text('Girar ruleta'));
    await tester.tap(find.text('Girar ruleta'));
    await tester.pumpAndSettle();
    final landed = titles.firstWhere(
      (title) => find.text(title).evaluate().isNotEmpty,
    );
    expect(find.text('Usar esta categoría'), findsOneWidget);

    await tester.ensureVisible(find.text('Usar esta categoría'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Usar esta categoría'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué quieren descubrir?'), findsOneWidget);

    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('Todo listo para jugar.'), findsOneWidget);

    await tester.ensureVisible(find.text('Comenzar'));
    await tester.tap(find.text('Comenzar'));
    await tester.pumpAndSettle();
    expect(started.single.categoryTitle, landed);
    expect(tester.takeException(), isNull);
  });

  testWidgets('has a return to the online setup at 200% text on a phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.reset);

    await _open(tester, _Remote(), (_) {}, startRoulette: false, textScale: 2);

    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.text('Continuar'));
    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.ensureVisible(find.text('Girar la ruleta'));
    await tester.tap(find.text('Girar la ruleta'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Ruleta de categorías'), findsOneWidget);
    await tester.ensureVisible(find.text('Girar ruleta'));
    expect(find.text('Girar ruleta').hitTestable(), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pump();
    expect(find.text('¿Qué quieren descubrir?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
