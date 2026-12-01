import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:si_te_pillara/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native secure storage and accessible local entry', (
    tester,
  ) async {
    const storage = FlutterSecureStorage();
    const key = 'pillara.release.smoke';
    try {
      await storage.write(key: key, value: 'test');
      expect(await storage.read(key: key), 'test');
    } finally {
      await storage.delete(key: key);
    }
    expect(await storage.read(key: key), isNull);

    final semantics = tester.ensureSemantics();
    try {
      app.main();
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    } finally {
      semantics.dispose();
    }
    final play = find.text('Jugar ahora');
    expect(play, findsOneWidget);
    await tester.ensureVisible(play);
    await tester.tap(play);
    await tester.pumpAndSettle();
    expect(find.text('Nueva partida'), findsOneWidget);
  });
}
