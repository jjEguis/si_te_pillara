import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/game/presentation/game_preparation.dart';
import 'package:si_te_pillara/features/game/presentation/game_question.dart';

void main() {
  Widget game(QuestionEmojiFont font, {Key? key}) => MaterialApp(
    theme: pillaraTheme(),
    home: GamePreparation(
      key: key,
      font: font,
      onBack: () {},
      child: Scaffold(
        body: QuestionOptions(
          options: const [
            (id: '1', label: '💌 Un mensaje que me haga reír'),
            (id: '2', label: '🌙 Un paseo de noche'),
          ],
          selected: null,
          onSelect: (_) {},
        ),
      ),
    ),
  );

  testWidgets('shows the options only after the font is registered', (
    tester,
  ) async {
    final loading = Completer<void>();
    var loads = 0;
    final font = QuestionEmojiFont(() {
      loads++;
      return loading.future;
    });

    await tester.pumpWidget(game(font, key: const ValueKey('initial')));
    expect(find.text('Preparando la partida…'), findsOneWidget);
    expect(find.byType(QuestionOptions), findsNothing);
    expect(loads, 1);

    loading.complete();
    await tester.pumpAndSettle();
    expect(find.text('Preparando la partida…'), findsNothing);
    final answer = tester.widget<Text>(
      find.text('💌 Un mensaje que me haga reír'),
    );
    expect(
      answer.style?.fontFamilyFallback,
      contains(QuestionEmojiFont.family),
    );

    await tester.pumpWidget(game(font, key: const ValueKey('rematch')));
    expect(find.text('Preparando la partida…'), findsNothing);
    expect(find.byType(QuestionOptions), findsOneWidget);
    expect(loads, 1);
  });

  testWidgets('a failed load can be retried before showing the options', (
    tester,
  ) async {
    var loads = 0;
    final font = QuestionEmojiFont(() async {
      if (++loads == 1) throw StateError('font unavailable');
    });

    await tester.pumpWidget(game(font));
    await tester.pumpAndSettle();
    expect(find.byType(QuestionOptions), findsNothing);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.byType(QuestionOptions), findsOneWidget);
    expect(loads, 2);
  });
}
