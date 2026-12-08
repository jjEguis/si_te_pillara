import 'dart:ui' show Size;

import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:si_te_pillara/features/catalog/data/asset_catalog_repository.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/main.dart';
import 'package:si_te_pillara/shared/widgets/floating_tab_bar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CatalogRepository widgetRepository;

  setUp(() => SharedPreferences.setMockInitialValues({}));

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
  });

  test(
    'all six categories load independent open and multiple-choice data',
    () async {
      final repository = AssetCatalogRepository();
      final categories = await repository.loadCategories();
      expect(categories.map((category) => category.id), CategoryId.values);
      final questionIds = <String>{};

      for (final category in categories) {
        final questions = await repository.loadQuestions(category.id);
        expect(questions.whereType<OpenQuestion>(), isNotEmpty);
        final multipleChoice = questions.whereType<MultipleChoiceQuestion>();
        expect(multipleChoice, isNotEmpty);
        for (final question in questions) {
          expect(question.prompt.trim(), isNotEmpty);
          expect(questionIds.add(question.id), isTrue);
        }
        for (final question in multipleChoice) {
          expect(question.options.length, greaterThan(1));
          expect(
            question.options.map((option) => option.id).toSet(),
            hasLength(question.options.length),
          );
          expect(
            question.options.every((option) => option.label.trim().isNotEmpty),
            isTrue,
          );
        }
      }
    },
  );

  for (final size in [const Size(360, 800), const Size(390, 844)]) {
    testWidgets('home, categories and navigation render at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(PillaraApp(repository: widgetRepository));
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();

      expect(find.text('Nuestra historia'), findsOneWidget);
      expect(
        tester.widget<FloatingTabBar>(find.byType(FloatingTabBar)).active,
        PillaraTab.categories,
      );
      await tester.tap(find.text('Nuevas'));
      await tester.pumpAndSettle();
      expect(find.text('Nuestra historia'), findsNothing);
      expect(find.text('Conexión profunda'), findsOneWidget);

      await tester.tap(find.text('Conexión profunda'));
      await tester.pumpAndSettle();
      expect(find.text('Abierta'), findsOneWidget);
      expect(find.text('Selección múltiple'), findsOneWidget);
      await tester.tap(find.text('Cerrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Inicio'));
      await tester.pumpAndSettle();
      expect(find.text('Jugar ahora'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('local blocks protect handoff and lead to details and rematch', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pumpAndSettle();

    Future<void> tap(String text) async {
      final widget = find.text(text);
      await tester.ensureVisible(widget);
      await tester.tap(widget);
      await tester.pumpAndSettle();
    }

    await tap('Jugar ahora');
    expect(find.text('Nueva partida'), findsOneWidget);
    await tap('Mixto');
    await tap('Selección múltiple');
    final names = find.byType(TextField);
    await tester.ensureVisible(names.first);
    await tester.enterText(names.first, 'Ana');
    await tester.ensureVisible(names.last);
    await tester.enterText(names.last, 'Luis');
    await tap('Comenzar');
    expect(find.text('Responde 1 de 10'), findsOneWidget);
    await tap('Preparar una cena');
    await tap('Enviar respuesta');
    expect(find.text('Responde 2 de 10'), findsOneWidget);
    expect(find.text('Pásale el teléfono a Luis'), findsNothing);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    expect(find.text('¿Abandonar la partida?'), findsOneWidget);
    await tap('Seguir jugando');

    for (var i = 0; i < 9; i++) {
      await tap('Omitir pregunta');
    }
    expect(find.text('Pásale el teléfono a Luis'), findsOneWidget);
    expect(find.text('Preparar una cena'), findsNothing);
    await tap('Estoy listo');
    expect(find.text('Responde 1 de 10'), findsOneWidget);
    await tap('Preparar una cena');
    await tap('Enviar respuesta');

    for (var player = 0; player < 2; player++) {
      expect(find.text('Preparar una cena'), findsNothing);
      await tap('Estoy listo');
      expect(find.text('Adivina 1 de 10'), findsOneWidget);
      await tap('Preparar una cena');
      await tap('Confirmar predicción');
    }

    expect(find.text('Empate'), findsOneWidget);
    expect(find.text('1 ronda jugada · 9 omitidas'), findsOneWidget);
    expect(find.text('Preparar una cena'), findsNothing);
    await tap('Ver detalle');
    expect(find.textContaining('Preparar una cena'), findsWidgets);
    await tap('Revancha');
    expect(find.text('Responde 1 de 10'), findsOneWidget);
    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();
    await tap('Abandonar');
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
    final scores = find.text('1');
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

  testWidgets('home actions have accessible labels', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      await tester.pumpWidget(PillaraApp(repository: widgetRepository));
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('the primary actions remain reachable with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(PillaraApp(repository: widgetRepository));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Jugar ahora'));
    await tester.tap(find.text('Jugar ahora'));
    await tester.pumpAndSettle();
    expect(find.text('Comenzar'), findsOneWidget);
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
