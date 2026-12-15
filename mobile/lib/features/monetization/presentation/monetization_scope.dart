import 'package:material_ui/material_ui.dart';

import '../monetization_controller.dart';

/// Expone el estado de monetización al árbol de widgets.
class MonetizationScope extends InheritedNotifier<MonetizationController> {
  const MonetizationScope({
    required MonetizationController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static MonetizationController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MonetizationScope>()?.notifier;

  static MonetizationController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'Falta MonetizationScope sobre este widget.');
    return controller!;
  }
}
