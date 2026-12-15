import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/game/presentation/game_reveal.dart';

Widget host(Widget child, {double scale = 1}) => MaterialApp(
  theme: pillaraTheme(),
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(scale)),
      child: Scaffold(
        body: Center(child: SizedBox(width: 340, child: child)),
      ),
    ),
  ),
);

void main() {
  for (final scale in [1.0, 1.15, 1.3, 1.5]) {
    testWidgets('response pair does not overflow at scale $scale', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const GameResponsePair(
            prediction: (label: 'Tu predicción', value: 'Nuestra primera cita'),
            answer: (
              label: 'Respuesta de tu pareja',
              value: 'Nuestra primera cita en el parque',
            ),
            correct: true,
          ),
          scale: scale,
        ),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
