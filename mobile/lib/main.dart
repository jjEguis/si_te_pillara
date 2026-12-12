import 'package:material_ui/material_ui.dart';

import 'app/router/app_router.dart';
import 'app/theme/pillara_theme.dart';
import 'features/catalog/data/asset_catalog_repository.dart';
import 'features/catalog/domain/catalog.dart';
import 'features/monetization/data/billing_service.dart';
import 'features/monetization/data/entitlement_repository.dart';
import 'features/monetization/monetization_controller.dart';
import 'features/monetization/presentation/monetization_scope.dart';
import 'features/online/data/online.dart';

void main() => runApp(PillaraApp(repository: AssetCatalogRepository()));

class PillaraApp extends StatefulWidget {
  const PillaraApp({
    required this.repository,
    this.online,
    this.billing,
    super.key,
  });

  final CatalogRepository repository;
  final OnlineRepository? online;
  final BillingService? billing;

  @override
  State<PillaraApp> createState() => _PillaraAppState();
}

class _PillaraAppState extends State<PillaraApp> {
  late final _online = widget.online ?? OnlineRepository();
  late final _monetization = MonetizationController(
    entitlements: EntitlementRepository(OnlineEntitlementApi(_online)),
    billing: widget.billing ?? createBillingService(),
    session: OnlineSessionState(_online),
  )..initialize();
  late final _router = buildRouter(widget.repository, _online);

  @override
  void dispose() {
    _router.dispose();
    _monetization.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MonetizationScope(
    controller: _monetization,
    child: MaterialApp.router(
      title: 'Si te pillara',
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: pillaraTheme(),
      routerConfig: _router,
    ),
  );
}
