import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/romantic_chrome_art.dart';

void main() {
  testWidgets('every Romantic Chrome asset is registered', (tester) async {
    for (final art in RomanticChromeArt.values) {
      final data = await rootBundle.load(art.asset);
      expect(data.lengthInBytes, greaterThan(0), reason: art.asset);
    }
  });

  testWidgets('decorative art stays out of the semantics tree', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RomanticChromeArtView(RomanticChromeArt.trophy, height: 80),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.excludeFromSemantics, isTrue);
    expect(image.semanticLabel, isNull);
  });

  testWidgets('meaningful art exposes a single label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RomanticChromeArtView(
            RomanticChromeArt.successHearts,
            height: 80,
            semanticLabel: 'Pareja vinculada',
          ),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Pareja vinculada'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('art keeps its proportion with BoxFit.contain', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: RomanticChromeArtView(
                RomanticChromeArt.onlineHearts,
                height: 100,
              ),
            ),
          ),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.fit, BoxFit.contain);
    expect(
      tester.getSize(find.byType(Image)).height,
      lessThanOrEqualTo(100),
    );
  });
}
