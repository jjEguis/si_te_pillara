import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/catalog/data/asset_catalog_repository.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';
import 'package:si_te_pillara/features/game/presentation/game_setup_page.dart';
import 'package:si_te_pillara/features/online/data/online.dart';

class _Catalog implements CatalogRepository {
  static const categories = [
    GameCategory(
      id: CategoryId.history,
      title: 'Nuestra historia',
      description: '',
      filters: {},
    ),
    GameCategory(
      id: CategoryId.knowledge,
      title: '¿Cuánto me conoces?',
      description: '',
      filters: {},
    ),
  ];

  @override
  Future<List<GameCategory>> loadCategories() async => categories;

  @override
  Future<List<CatalogQuestion>> loadQuestions(CategoryId category) async => [];
}

class _Remote extends OnlineRepository {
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
}

Future<void> _open(
  WidgetTester tester, {
  bool online = false,
  double textScale = 1,
  Size size = const Size(390, 844),
  ValueChanged<LocalGame>? onStart,
  CatalogRepository? repository,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: pillaraTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: GameSetupPage(
        repository: repository ?? AssetCatalogRepository(),
        online: _Remote(),
        startOnline: online,
        onBack: () {},
        onPair: () {},
        onStart: onStart ?? (_) {},
        onRemote: (_) {},
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(
  WidgetTester tester,
  String text, {
  bool settle = true,
}) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('local setup walks through the four steps and starts', (
    tester,
  ) async {
    final started = <LocalGame>[];
    await _open(tester, onStart: started.add);

    expect(find.text('¿Cómo quieren jugar?'), findsOneWidget);
    await _tap(tester, 'Continuar');

    expect(find.text('¿Quiénes van a jugar?'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Ana');
    await tester.enterText(find.byType(TextField).last, 'Luis');
    await _tap(tester, 'Continuar');

    expect(find.text('¿Qué quieren descubrir?'), findsOneWidget);
    final categories = await AssetCatalogRepository().loadCategories();
    await _tap(tester, categories.first.title);
    await _tap(tester, 'Continuar');

    expect(find.text('Todo listo para jugar.'), findsOneWidget);
    expect(find.text('Ana y Luis'), findsOneWidget);
    await _tap(tester, 'Comenzar');

    expect(started.single.first, 'Ana');
    expect(started.single.second, 'Luis');
    expect(tester.takeException(), isNull);
  });

  testWidgets('online setup reaches the categories after linking', (
    tester,
  ) async {
    await _open(tester, online: true);

    await _tap(tester, 'Continuar');
    expect(find.text('Una partida, dos corazones.'), findsOneWidget);
    await _tap(tester, 'Continuar');

    expect(find.text('¿Qué quieren descubrir?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final online in [false, true]) {
    testWidgets('${online ? 'online' : 'local'} setup survives 200% text', (
      tester,
    ) async {
      await _open(
        tester,
        online: online,
        textScale: 2,
        size: const Size(360, 800),
        repository: _Catalog(),
      );

      await _tap(tester, 'Continuar', settle: false);
      expect(
        find.text(
          online ? 'Una partida, dos corazones.' : '¿Quiénes van a jugar?',
        ),
        findsOneWidget,
      );
      expect(find.text('Continuar').hitTestable(), findsOneWidget);
      await _tap(tester, 'Continuar', settle: false);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('¿Qué quieren descubrir?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
