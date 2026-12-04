import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/app/theme/pillara_theme.dart';
import 'package:si_te_pillara/features/online/data/online.dart';
import 'package:si_te_pillara/features/online/presentation/account_page.dart';

void main() {
  for (final register in [true, false]) {
    testWidgets(
      'email remains visible on account screen without Google configuration (register: $register)',
      (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            theme: pillaraTheme(),
            home: AccountPage(
              repository: OnlineRepository(),
              register: register,
              onBack: () {},
              onSuccess: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('El acceso con Google todavía no está disponible.'),
          findsOneWidget,
        );
        expect(find.text('Correo electrónico'), findsOneWidget);
        expect(find.text('Contraseña'), findsOneWidget);
        expect(
          find.text(register ? 'Crear cuenta' : 'Iniciar sesión'),
          findsNWidgets(2),
        );
      },
    );
  }
}
