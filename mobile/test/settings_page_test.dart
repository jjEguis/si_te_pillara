import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/settings/presentation/settings_page.dart';

Widget _page({VoidCallback? onCouple, VoidCallback? onBack}) => MaterialApp(
  theme: pillaraTheme(),
  home: SettingsPage(onBack: onBack ?? () {}, onCouple: onCouple ?? () {}),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('settings lists every section and marks the unavailable ones', (
    tester,
  ) async {
    var couple = 0;
    await tester.pumpWidget(_page(onCouple: () => couple++));
    await tester.pumpAndSettle();

    expect(find.text('Ajustes'), findsOneWidget);
    for (final label in [
      'Cuenta y pareja',
      'Notificaciones',
      'Sonidos',
      'Vibración',
      'Tema',
      'Idioma',
      'Privacidad',
      'Acerca de',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Próximamente'), findsNWidgets(3));
    expect(find.text('Oscuro'), findsOneWidget);
    expect(find.text('Español'), findsOneWidget);

    await _tap(tester, find.text('Cuenta y pareja'));
    expect(couple, 1);
  });

  testWidgets('theme and language sheets keep future options disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Tema'));
    final sheet = find.byType(BottomSheet);
    expect(find.text('Oscuro'), findsNWidgets(2));
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Sistema'), findsOneWidget);
    expect(
      find.descendant(of: sheet, matching: find.text('Próximamente')),
      findsNWidgets(2),
    );
    // Las opciones futuras no se pueden elegir.
    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();
    expect(find.text('Claro'), findsOneWidget);
    await _tap(tester, find.text('Oscuro').last);

    await _tap(tester, find.text('Idioma'));
    expect(find.text('Español'), findsNWidgets(2));
    expect(find.text('Inglés'), findsOneWidget);
    expect(find.text('Portugués'), findsOneWidget);
  });

  testWidgets('privacy explains the data and leads to couple management', (
    tester,
  ) async {
    var couple = 0;
    await tester.pumpWidget(_page(onCouple: () => couple++));
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Privacidad'));
    expect(find.textContaining('No vendemos tus datos'), findsOneWidget);
    await _tap(tester, find.text('Gestionar cuenta y pareja'));
    expect(couple, 1);
  });

  testWidgets('about shows the version and the licenses entry', (tester) async {
    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Acerca de'));
    expect(find.text('Versión $appVersion'), findsOneWidget);
    expect(find.text('Licencias'), findsOneWidget);
    await _tap(tester, find.text('Cerrar'));
    expect(find.text('Versión $appVersion'), findsNothing);
  });

  testWidgets('settings fit at 360x800 with 200% text', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(_page());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Acerca de'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
