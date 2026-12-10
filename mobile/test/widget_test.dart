import 'dart:async';
import 'dart:ui' show Size;

import 'package:flutter/services.dart'
    show FontLoader, LogicalKeyboardKey, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart'
    show
        AnimatedScale,
        FractionallySizedBox,
        Icon,
        Image,
        MaterialApp,
        Scaffold,
        MediaQuery,
        SizedBox,
        TextField,
        ValueKey;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/catalog/data/asset_catalog_repository.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/catalog/presentation/categories_page.dart';
import 'package:si_te_pillara/features/catalog/presentation/category_art.dart';
import 'package:si_te_pillara/features/catalog/presentation/category_card.dart';
import 'package:si_te_pillara/features/game/domain/local_game.dart';
import 'package:si_te_pillara/features/game/data/local_game_history.dart';
import 'package:si_te_pillara/features/game/presentation/local_statistics_page.dart';
import 'package:si_te_pillara/features/online/data/online.dart';
import 'package:si_te_pillara/features/game/presentation/game_preparation.dart';
import 'package:si_te_pillara/features/game/presentation/game_question.dart';
import 'package:si_te_pillara/features/game/presentation/local_game_page.dart';
import 'package:si_te_pillara/features/game/presentation/game_scoreboard.dart';
import 'package:si_te_pillara/main.dart';
import 'package:si_te_pillara/shared/widgets/design_widgets.dart';
import 'package:si_te_pillara/shared/widgets/floating_tab_bar.dart';
import 'package:si_te_pillara/shared/widgets/sliding_segments.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CatalogRepository widgetRepository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  setUpAll(() async {
    final source = AssetCatalogRepository();
    final categories = await source.loadCategories();
    widgetRepository = _LoadedCatalog(categories, {
      for (final category in categories)
        category.id: await source.loadQuestions(category.id),
    });

    for (final (family, file) in [
      ('Playfair Display', 'PlayfairDisplay.ttf'),
      ('Manrope', 'Manrope.ttf'),
    ]) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$file'))).load();
    }
    expect(await QuestionEmojiFont.shared.prepare(), isTrue);
  });

  test('all six categories load independent multiple-choice data', () async {
    final repository = AssetCatalogRepository();
    final categories = await repository.loadCategories();
    expect(categories.map((category) => category.id), CategoryId.values);
    final questionIds = <String>{};
    final emoji = RegExp(
      r'^[\u2190-\u2bff\u{1f000}-\u{1faff}][^ ]* .+',
      unicode: true,
    );
    final filler = RegExp(
      r'^(sí|si|no|no lo sé|no sé|no estoy seguro/a|prefiero no responder|tal vez|depende|no aplica|otra opción|otro lugar)[.! ]*$',
      caseSensitive: false,
    );

    for (final category in categories) {
      final questions = await repository.loadQuestions(category.id);
      expect(questions.whereType<OpenQuestion>(), isEmpty);
      final multipleChoice = questions.whereType<MultipleChoiceQuestion>();
      expect(multipleChoice, isNotEmpty);
      for (final question in questions) {
        expect(question.prompt.trim(), isNotEmpty);
        expect(questionIds.add(question.id), isTrue);
      }
      for (final question in multipleChoice) {
        expect(question.options, hasLength(4), reason: question.id);
        expect(
          question.options.map((option) => option.id).toSet(),
          hasLength(question.options.length),
        );
        final labels = <String>{};
        for (final option in question.options) {
          expect(option.label, matches(emoji), reason: question.id);
          final text = option.label.substring(option.label.indexOf(' ') + 1);
          expect(text, isNot(matches(filler)), reason: question.id);
          expect(labels.add(text.toLowerCase()), isTrue, reason: question.id);
        }
      }
    }
  });

  test('every category has its Romantic Chrome art', () async {
    for (final id in CategoryId.values) {
      final data = await rootBundle.load(id.artAsset);
      expect(data.lengthInBytes, greaterThan(0), reason: id.name);
    }
  });

  for (final size in [
    const Size(320, 800),
    const Size(360, 800),
    const Size(390, 844),
    const Size(1024, 853),
  ]) {
    testWidgets('home, categories and navigation render at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(PillaraApp(repository: widgetRepository));
      await tester.pump();

      final photo = tester.getRect(find.byType(Image));
      final title = tester.getRect(find.text('¿Cuánto nos conocemos?'));
      final wordmark = tester.getRect(find.byType(BrandWordmark));
      final heart = tester.getRect(find.byIcon(PillaraIcons.heart));
      final play = tester.getRect(
        find.ancestor(
          of: find.text('Jugar ahora'),
          matching: find.byType(PillButton),
        ),
      );
      expect(title.center.dy, lessThan(photo.center.dy));
      expect(wordmark.center.dy, lessThan(photo.center.dy));
      expect(heart.center.dy, lessThan(photo.center.dy));
      expect(heart.center.dx, lessThan(wordmark.center.dx));
      expect(play.center.dy, greaterThan(photo.center.dy));
      expect(play.center.dx, closeTo(photo.center.dx, 1));
      expect(find.text('Jugar ahora'), findsOneWidget);
      expect(find.text('Vincular pareja'), findsOneWidget);
      expect(
        tester.widget<FloatingTabBar>(find.byType(FloatingTabBar)).active,
        PillaraTab.home,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(FloatingTabBar),
          matching: find.text('Categorías'),
        ),
      );
      await tester.pump();
      final categoryIcon = find.descendant(
        of: find.byType(FloatingTabBar),
        matching: find.byIcon(PillaraTab.categories.icon),
      );
      expect(
        tester.widget<Icon>(categoryIcon).shadows!.first.blurRadius,
        greaterThan(12),
      );
      await tester.pump(const Duration(milliseconds: 120));
      expect(
        tester.widget<Icon>(categoryIcon).shadows!.first.blurRadius,
        greaterThan(20),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<Icon>(categoryIcon).shadows!.single.blurRadius, 12);

      expect(find.text('Nuestra historia'), findsOneWidget);
      expect(
        find.text('Elige un tema y descubre cuánto se conocen.'),
        findsOneWidget,
      );
      final cards = find.byType(CategoryCard);
      final first = tester.getTopLeft(cards.at(0));
      final second = tester.getTopLeft(cards.at(1));
      if (size.width == 320) {
        expect(second.dx, first.dx);
        expect(second.dy, greaterThan(first.dy));
      } else {
        expect(second.dx, greaterThan(first.dx));
        expect(second.dy, first.dy);
        expect(
          tester.getSize(cards.at(0)).height,
          closeTo(tester.getSize(cards.at(1)).height, .5),
        );
        expect(tester.getSize(cards.at(0)).height, greaterThan(150));
      }
      expect(
        tester.widget<FloatingTabBar>(find.byType(FloatingTabBar)).active,
        PillaraTab.categories,
      );
      final indicator = find.descendant(
        of: find.byType(SlidingSegments<CategoryFilter>),
        matching: find.byType(FractionallySizedBox),
      );
      final start = tester.getTopLeft(indicator).dx;
      await tester.tap(find.text('Nuevas'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final middle = tester.getTopLeft(indicator).dx;
      await tester.pumpAndSettle();
      expect(middle, greaterThan(start));
      expect(tester.getTopLeft(indicator).dx, greaterThan(middle));
      expect(find.text('Nuestra historia'), findsNothing);
      expect(find.text('Conexión profunda'), findsOneWidget);

      final symbol = find.byKey(const ValueKey('category-emblem-connection'));
      final restingHeight = tester.getCenter(symbol).dy;
      await tester.tap(find.text('Conexión profunda'));
      await tester.tap(find.text('Conexión profunda'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.getCenter(symbol).dy, lessThan(restingHeight));
      expect(find.text('Preguntas de ejemplo'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Abierta'), findsNothing);
      expect(find.text('Selección múltiple'), findsNWidgets(2));
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inicio'));
      await tester.pump();
      expect(find.text('Jugar ahora'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('settings open from home and come back', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pump();

    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Ajustes'), findsOneWidget);
    expect(find.text('Notificaciones'), findsOneWidget);

    await tester.tap(find.byTooltip('Volver'));
    // Inicio mantiene animado el fondo; no se espera a que se detenga.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Jugar ahora'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('local blocks protect handoff and lead to details and rematch', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pump();

    Future<void> tap(String text, {bool settle = true}) async {
      final widget = find.text(text);
      await tester.ensureVisible(widget);
      await tester.tap(widget);
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
      }
    }

    String firstOption() => tester
        .widget<QuestionOptions>(find.byType(QuestionOptions))
        .options
        .first
        .label;

    await tap('Jugar ahora');
    expect(find.text('¿Cómo quieren jugar?'), findsOneWidget);
    await tap('Continuar');
    expect(find.text('¿Quiénes van a jugar?'), findsOneWidget);
    final names = find.byType(TextField);
    await tester.ensureVisible(names.first);
    await tester.enterText(names.first, 'Ana');
    await tester.ensureVisible(names.last);
    await tester.enterText(names.last, 'Luis');
    await tap('Continuar');
    await tap('Continuar');
    await tap('Comenzar');
    expect(find.text('Responde 1 de 10'), findsOneWidget);
    final initialOption = firstOption();
    await tap(initialOption);
    final send = find.text('Enviar respuesta');
    await tester.tap(send);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.text('Responde 2 de 10'), findsOneWidget);
    expect(find.text('Pásale el teléfono a Luis'), findsNothing);

    // Ya no existe la opción de omitir la pregunta.
    expect(find.text('Omitir pregunta'), findsNothing);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('¿Abandonar la partida?'), findsOneWidget);
    await tap('Seguir jugando');

    // Ana completa sus 10 respuestas.
    for (var round = 2; round <= 10; round++) {
      expect(find.text('Responde $round de 10'), findsOneWidget);
      await tap(firstOption());
      await tap('Enviar respuesta');
    }
    expect(find.text('Pásale el teléfono a Luis'), findsOneWidget);
    expect(find.byType(QuestionOptions), findsNothing);
    await tap('Estoy listo');
    // Luis responde las suyas.
    for (var round = 1; round <= 10; round++) {
      expect(find.text('Responde $round de 10'), findsOneWidget);
      await tap(firstOption());
      await tap('Enviar respuesta');
    }

    // Cada jugador predice las respuestas del otro.
    for (var player = 0; player < 2; player++) {
      expect(find.byType(QuestionOptions), findsNothing);
      await tap('Vamos a adivinar');
      for (var round = 1; round <= 10; round++) {
        expect(find.text('Adivina $round de 10'), findsOneWidget);
        await tap(firstOption());
        await tap('Confirmar predicción');
      }
    }

    expect(find.text('Empate'), findsOneWidget);
    expect(find.text('10 rondas jugadas'), findsOneWidget);
    expect(find.byType(QuestionOptions), findsNothing);
    await tap('Ver detalle');
    expect(find.textContaining(initialOption), findsWidgets);
    await tap('Jugar de nuevo');
    expect(find.text('¿Qué quieren descubrir?'), findsOneWidget);
    await tap('Continuar');
    await tap('Comenzar');
    expect(find.text('Responde 1 de 10'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    await tap('Abandonar', settle: false);
    await tester.pump(const Duration(milliseconds: 400));
    await tap('Estadísticas');
    expect(find.text('1 partida'), findsOneWidget);
    await tap('Historial');
    expect(find.text('Partida competitiva'), findsOneWidget);
    expect(find.text('Ana'), findsNothing);
    await tap('Partida competitiva');
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Luis'), findsOneWidget);
    expect(find.text('Jugadores'), findsOneWidget);
    expect(find.text('Partida'), findsOneWidget);
    final scores = find.text('10');
    expect(scores, findsNWidgets(2));
    for (final (index, name) in ['Ana', 'Luis'].indexed) {
      final namePosition = tester.getTopLeft(find.text(name));
      final scorePosition = tester.getTopLeft(scores.at(index));
      expect(scorePosition.dy, namePosition.dy);
      expect(scorePosition.dx, greaterThan(namePosition.dx));
    }
    expect(find.text('Categoría\nNuestra historia'), findsOneWidget);
    expect(find.text('Tipo de preguntas\nSelección múltiple'), findsOneWidget);
  });

  testWidgets('results count up once and respect reduced motion', (
    tester,
  ) async {
    Future<void> showScoreboard({
      required bool reduceMotion,
      bool tied = false,
    }) => tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        home: GameScoreboard(
          players: [
            (name: 'Ana', score: 8),
            (name: 'Luis', score: tied ? 8 : 6),
          ],
          competitive: true,
          opportunities: 10,
          winner: tied ? null : 0,
        ),
      ),
    );

    await showScoreboard(reduceMotion: false);
    expect(find.text('0 / 10'), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 320));
    final hearts = find.byIcon(PillaraIcons.heart);
    // Los dos corazones que acompañan al porcentaje; el trofeo ahora es PNG.
    expect(hearts, findsNWidgets(2));
    expect(find.text('0 / 10'), findsNothing);
    expect(find.text('8 / 10'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('8 / 10'), findsOneWidget);
    expect(find.text('6 / 10'), findsOneWidget);
    await showScoreboard(reduceMotion: false);
    expect(find.text('8 / 10'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await showScoreboard(reduceMotion: true);
    expect(find.text('8 / 10'), findsOneWidget);
    expect(find.text('6 / 10'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await showScoreboard(reduceMotion: false, tied: true);
    await tester.pump(const Duration(milliseconds: 320));
    // Los dos del porcentaje más los cuatro de la celebración de empate.
    expect(hearts, findsNWidgets(6));
    await tester.pumpAndSettle();
    expect(hearts, findsNWidgets(2));
  });

  testWidgets('long open answers stay private and are legible at 200%', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final game = LocalGame(
      first: 'Ana',
      second: 'Luis',
      mode: GameMode.competitive,
      questions: const [
        OpenQuestion(id: 'open', prompt: '¿Cómo sería nuestra tarde perfecta?'),
      ],
    );
    final privateAnswer = List.filled(8, 'Pasear juntos. ').join().trim();
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: child!,
        ),
        home: LocalGamePage(game: game, onExit: () {}, onFinish: () {}),
      ),
    );

    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.pump();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final (index, (input, action)) in [
      (privateAnswer, 'Enviar respuesta'),
      ('Tomar un café', 'Enviar respuesta'),
      ('Tomar un café', 'Confirmar predicción'),
      (privateAnswer, 'Confirmar predicción'),
    ].indexed) {
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).autofillHints, isNull);
      await tester.ensureVisible(field);
      await tester.pump();
      await tester.enterText(field, input);
      await tester.pump();
      await tap(action);
      expect(find.byType(TextField), findsNothing);
      expect(find.text(privateAnswer), findsNothing);
      await tap(index == 1 || index == 2 ? 'Vamos a adivinar' : 'Estoy listo');
    }

    expect(find.text(privateAnswer), findsWidgets);
    expect(find.text('Respuesta de Ana'), findsOneWidget);
    expect(find.text('Predicción de Luis'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'historical results start at the final score without celebration',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: GameScoreboard(
            players: [(name: 'Ana', score: 8), (name: 'Luis', score: 8)],
            competitive: true,
            opportunities: 10,
            winner: null,
            animate: false,
          ),
        ),
      );

      expect(find.text('8 / 10'), findsNWidgets(2));
      await tester.pump(const Duration(milliseconds: 350));
      // Solo quedan los corazones que acompañan al porcentaje, sin celebración.
      expect(find.byIcon(PillaraIcons.heart), findsNWidgets(2));
    },
  );

  testWidgets('home actions have accessible labels', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(PillaraApp(repository: widgetRepository));
      await tester.pump();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('home press respects reduced motion ($reduceMotion)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: pillaraTheme(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: child!,
          ),
          home: Scaffold(
            body: PillButton(
              label: 'Jugar ahora',
              primary: true,
              reactive: true,
              onPressed: () {},
            ),
          ),
        ),
      );
      final button = find.text('Jugar ahora');
      final scale = find.byType(AnimatedScale);
      final gesture = await tester.startGesture(tester.getCenter(button));
      await tester.pump();

      if (reduceMotion) {
        expect(scale, findsNothing);
      } else {
        expect(tester.widget<AnimatedScale>(scale).scale, .97);
      }
      await gesture.up();
      await tester.pumpAndSettle();
      if (!reduceMotion) expect(tester.widget<AnimatedScale>(scale).scale, 1);
    });
  }

  testWidgets('categories show loading, retry an error, and report empty', (
    tester,
  ) async {
    final catalog = _RetryCatalog();
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: Scaffold(
          body: CategoriesPage(repository: catalog, onPlay: (_) {}),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Cargando categorías'), findsOneWidget);

    catalog.firstLoad.completeError(StateError('catálogo no disponible'));
    await tester.pump();
    final retry = find.text('No pudimos cargar el catálogo. Reintentar');
    expect(retry, findsOneWidget);
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(
      find.text('Todavía no hay categorías para este filtro.'),
      findsOneWidget,
    );
    expect(retry, findsNothing);
  });

  testWidgets('filters and the category preview remain usable at 200%', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(FloatingTabBar),
        matching: find.text('Categorías'),
      ),
    );
    await tester.pumpAndSettle();
    final cards = find.byType(CategoryCard);
    final first = tester.getTopLeft(cards.at(0));
    final second = tester.getTopLeft(cards.at(1));
    expect(second.dx, first.dx);
    expect(second.dy, greaterThan(first.dy));

    await tester.tap(find.text('Nuevas'));
    await tester.pumpAndSettle();
    final category = find.text('Conexión profunda');
    await tester.ensureVisible(category);
    await tester.pump();
    await tester.tap(category);
    await tester.pumpAndSettle();

    expect(find.text('Preguntas de ejemplo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('statistics summarize the latest match and keep older ones', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local_match_history_v1': [
        '{"finishedAt":"2026-12-08T12:00:00Z","mode":"competitive",'
            '"firstScore":8,"secondScore":7,"rounds":10,'
            '"firstName":"Ana","secondName":"Luis",'
            '"categoryTitle":"Nuestra historia","questionKind":"mixed"}',
        '{"finishedAt":"2026-12-06T12:00:00Z","mode":"competitive",'
            '"firstScore":10,"secondScore":6,"rounds":10}',
      ],
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(FloatingTabBar),
        matching: find.text('Estadísticas'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Última partida'), findsOneWidget);
    expect(find.text('8 · 7'), findsNWidgets(2));
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Luis'), findsOneWidget);
    expect(find.text('Nuestra historia'), findsOneWidget);
    expect(find.text('78%'), findsNWidgets(2));
    expect(find.text('Partida competitiva'), findsOneWidget);

    await tester.tap(find.text('Partida competitiva'));
    await tester.pumpAndSettle();
    expect(find.text('Partida competitiva'), findsNWidgets(2));
    await tester.tap(find.text('Partida competitiva').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Esta partida no tiene nombres guardados.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('statistics combine online and local matches in the same view', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local_match_history_v1': [
        '{"finishedAt":"2026-12-08T12:00:00Z","mode":"competitive",'
            '"firstScore":8,"secondScore":6,"rounds":10,'
            '"categoryTitle":"Nuestra historia","questionKind":"multiple"}',
      ],
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    String? opened;
    await tester.pumpWidget(
      MaterialApp(
        theme: pillaraTheme(),
        home: Scaffold(
          body: LocalStatisticsPage(
            history: const LocalGameHistory(),
            online: _OnlineHistory(failFirst: true),
            onPlay: () {},
            onOnlineGame: (id) => opened = id,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 partida'), findsOneWidget);
    final retry = find.text('Reintentar carga de partidas en línea');
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Historial'), -200);

    expect(find.text('2 partidas'), findsOneWidget);
    expect(find.text('85%'), findsNWidgets(2));
    expect(find.text('10 · 10'), findsNWidgets(2));
    expect(find.textContaining('En línea'), findsWidgets);
    expect(find.textContaining('Local'), findsWidgets);

    await tester.tap(find.text('Historial'));
    await tester.pumpAndSettle();
    final online = find.text('Nuestro futuro');
    final local = find.text('Partida competitiva');
    expect(tester.getTopLeft(online).dy, lessThan(tester.getTopLeft(local).dy));
    await tester.tap(online);
    await tester.pumpAndSettle();
    final result = find.text('Ver resultado');
    await tester.ensureVisible(result);
    await tester.pumpAndSettle();
    await tester.tap(result);
    expect(opened, 'online-game');
  });

  testWidgets('the primary actions remain reachable with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pump();
    expect(find.text('Vincular pareja'), findsOneWidget);
    await tester.ensureVisible(find.text('Jugar ahora'));
    await tester.tap(find.text('Jugar ahora'));
    await tester.pumpAndSettle();
    expect(find.text('Continuar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home actions are reachable and activatable by keyboard', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    // El primer foco es el acceso a Ajustes; el segundo, la acción principal.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('Continuar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _LoadedCatalog implements CatalogRepository {
  const _LoadedCatalog(this.categories, this.questions);

  final List<GameCategory> categories;
  final Map<CategoryId, List<CatalogQuestion>> questions;

  @override
  Future<List<GameCategory>> loadCategories() async => categories;

  @override
  Future<List<CatalogQuestion>> loadQuestions(CategoryId category) async =>
      questions[category]!;
}

class _RetryCatalog implements CatalogRepository {
  final firstLoad = Completer<List<GameCategory>>();
  bool _didRequest = false;

  @override
  Future<List<GameCategory>> loadCategories() {
    if (_didRequest) return Future.value([]);
    _didRequest = true;
    return firstLoad.future;
  }

  @override
  Future<List<CatalogQuestion>> loadQuestions(CategoryId category) =>
      throw StateError('This catalog has no categories');
}

class _OnlineHistory extends OnlineRepository {
  _OnlineHistory({this.failFirst = false});

  final bool failFirst;
  int _requests = 0;

  OnlineGame _match({bool details = false}) => OnlineGame({
    'gameId': 'online-game',
    'categoryId': 'future',
    'categoryTitle': 'Nuestro futuro',
    'mode': 'competitive',
    'questionType': 'multiple',
    'createdBy': 'ana',
    'status': 'COMPLETED',
    'questionCount': 10,
    'version': 6,
    'completedAt': '2026-12-09T12:00:00Z',
    if (details) ...{
      'playedRounds': 10,
      'players': [
        {'userId': 'ana', 'displayName': 'Ana', 'score': 10},
        {'userId': 'luis', 'displayName': 'Luis', 'score': 10},
      ],
    },
  });

  @override
  Future<({List<OnlineGame> games, String? next})> list({
    bool history = false,
    String? cursor,
    int? limit,
  }) async {
    if (_requests++ == 0 && failFirst) {
      throw const OnlineError('CONNECTION', 'Sin conexión');
    }
    return (games: [_match()], next: null);
  }

  @override
  Future<OnlineGame> get(String id) async => _match(details: true);

  @override
  Future<OnlineStatistics> statistics() async =>
      (matches: 1, wins: 0, losses: 0, ties: 1, correct: 20, opportunities: 20);
}
