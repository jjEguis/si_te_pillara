import 'package:material_ui/material_ui.dart';

import 'app/router/app_router.dart';
import 'app/theme/pillara_theme.dart';
import 'features/catalog/data/asset_catalog_repository.dart';
import 'features/catalog/domain/catalog.dart';

void main() => runApp(PillaraApp(repository: AssetCatalogRepository()));

class PillaraApp extends StatefulWidget {
  const PillaraApp({required this.repository, super.key});

  final CatalogRepository repository;

  @override
  State<PillaraApp> createState() => _PillaraAppState();
}

class _PillaraAppState extends State<PillaraApp> {
  late final _router = buildRouter(widget.repository);

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Si te pillara',
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: pillaraTheme(),
    routerConfig: _router,
  );
}
