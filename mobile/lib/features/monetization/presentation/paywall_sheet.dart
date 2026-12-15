import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../monetization_controller.dart';
import 'monetization_scope.dart';

/// Paywall del Plan de por vida. Siempre ofrece una salida secundaria.
Future<void> showPaywall(
  BuildContext context, {
  required VoidCallback onLogin,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: PillaraTokens.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  builder: (sheet) => SafeArea(
    child: PaywallSheet(
      onExit: () => Navigator.pop(sheet),
      onLogin: () {
        Navigator.pop(sheet);
        onLogin();
      },
    ),
  ),
);

class PaywallSheet extends StatefulWidget {
  const PaywallSheet({required this.onExit, required this.onLogin, super.key});

  final VoidCallback onExit;
  final VoidCallback onLogin;

  @override
  State<PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<PaywallSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(MonetizationScope.of(context).syncSession());
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = MonetizationScope.of(context);
    final type = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        22,
        12,
        22,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: PillaraTokens.muted.withValues(alpha: .35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Icon(
              PillaraIcons.sparkle,
              size: 34,
              color: PillaraTokens.pink,
            ),
            const SizedBox(height: 10),
            Text(
              'Si te pillara Premium',
              textAlign: TextAlign.center,
              style: type.displaySmall?.copyWith(fontSize: 29),
            ),
            const SizedBox(height: 6),
            Text(
              'Una sola compra. Para siempre.',
              textAlign: TextAlign.center,
              style: type.bodyMedium?.copyWith(color: PillaraTokens.muted),
            ),
            const SizedBox(height: 18),
            const _Benefit(text: 'Juega sin anuncios para siempre'),
            const _Benefit(
              text: 'Desbloquea Preguntas trampa y Sin filtro completas',
            ),
            const _Benefit(text: 'Sin suscripciones ni pagos repetidos'),
            const _Benefit(text: 'Se restaura en otro teléfono con tu cuenta'),
            const SizedBox(height: 22),
            if (controller.premium.premium)
              const _ActivePlan()
            else
              _purchase(controller),
            if (controller.error case final String error) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  error,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ],
            const SizedBox(height: 6),
            TextButton(
              onPressed: widget.onExit,
              child: const Text('Volver a categorías gratis'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _purchase(MonetizationController controller) {
    final product = controller.lifetime;
    final Widget action;
    if (!controller.supported) {
      action = const PillButton(
        label: 'Disponible en Google Play',
        onPressed: null,
      );
    } else if (!controller.signedIn) {
      action = PillButton(
        label: 'Inicia sesión para comprar',
        icon: PillaraIcons.user,
        primary: true,
        onPressed: widget.onLogin,
      );
    } else if (product == null) {
      action = const PillButton(label: 'Cargando precio…', onPressed: null);
    } else {
      action = PillButton(
        label: controller.busy
            ? 'Procesando…'
            : 'Desbloquear por ${product.price}',
        icon: PillaraIcons.sparkle,
        primary: true,
        onPressed: controller.busy ? null : controller.buy,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        action,
        if (controller.supported && controller.signedIn)
          TextButton(
            onPressed: controller.busy ? null : controller.restore,
            child: const Text('Restaurar compra'),
          ),
      ],
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          PillaraIcons.checkCircle,
          size: 19,
          color: PillaraTokens.pink,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}

class _ActivePlan extends StatelessWidget {
  const _ActivePlan();

  @override
  Widget build(BuildContext context) => GlassCard(
    radius: 18,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(PillaraIcons.checkCircle, color: PillaraTokens.pink),
          const SizedBox(width: 10),
          Text(
            'Tu Plan de por vida está activo',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ],
      ),
    ),
  );
}
