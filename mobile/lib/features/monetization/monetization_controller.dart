import 'dart:async';

import 'package:flutter/foundation.dart';

import 'data/billing_service.dart';
import 'data/entitlement_repository.dart';
import 'domain/premium.dart';

class MonetizationController extends ChangeNotifier {
  MonetizationController({
    required this.entitlements,
    required this.billing,
    required this.session,
  });

  final EntitlementRepository entitlements;
  final BillingService billing;
  final SessionState session;

  PremiumStatus _premium = const PremiumStatus();
  BillingProduct? _lifetime;
  StreamSubscription<StorePurchase>? _purchases;
  bool _signedIn = false;
  bool _supported = false;
  bool _busy = false;
  String? _error;

  PremiumStatus get premium => _premium;
  BillingProduct? get lifetime => _lifetime;
  bool get signedIn => _signedIn;
  bool get supported => _supported;
  bool get busy => _busy;
  String? get error => _error;

  Future<void> initialize() async {
    try {
      _premium = await entitlements.load();
    } catch (_) {
      // En plataformas sin almacenamiento local se empieza sin entitlement.
    }
    notifyListeners();
    try {
      _supported = await billing.available();
    } catch (_) {
      _supported = false;
    }
    if (_supported) {
      _purchases = billing.purchases.listen(_onPurchase);
      try {
        _lifetime = await billing.lifetimeProduct();
      } catch (_) {
        _lifetime = null;
      }
    }
    await syncSession();
  }

  /// Refresca la sesión y el entitlement; se llama al abrir el paywall.
  Future<void> syncSession() async {
    try {
      _signedIn = await session.hasSession();
      if (_signedIn) {
        _premium = await entitlements.refresh();
      } else {
        _premium = const PremiumStatus();
        await entitlements.clear();
      }
    } catch (_) {
      _signedIn = false;
      _premium = const PremiumStatus();
    }
    notifyListeners();
  }

  Future<void> buy() async {
    final product = _lifetime;
    if (product == null || _busy) return;
    if (!_signedIn) {
      _error = 'Inicia sesión para comprar el Plan de por vida.';
      notifyListeners();
      return;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await billing.buyLifetime(product);
    } catch (_) {
      _busy = false;
      _error = 'No pudimos iniciar la compra. Inténtalo de nuevo.';
      notifyListeners();
    }
  }

  Future<void> restore() async {
    if (_busy) return;
    if (!_signedIn) {
      _error = 'Inicia sesión para restaurar tu compra.';
      notifyListeners();
      return;
    }
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await billing.restore();
    } catch (_) {
      _busy = false;
      _error = 'No pudimos restaurar la compra. Inténtalo de nuevo.';
      notifyListeners();
    }
  }

  Future<void> _onPurchase(StorePurchase purchase) async {
    switch (purchase.state) {
      case StorePurchaseState.pending:
        _busy = true;
        _error = null;
      case StorePurchaseState.purchased || StorePurchaseState.restored:
        try {
          _premium = await entitlements.verify(
            productId: purchase.productId,
            purchaseToken: purchase.token,
          );
          await billing.complete(purchase);
          _error = null;
        } catch (_) {
          _error = 'La compra se hizo, pero no pudimos activarla. Revisa tu conexión y pulsa Restaurar compra.';
        }
        _busy = false;
      case StorePurchaseState.canceled:
        _busy = false;
      case StorePurchaseState.error:
        _busy = false;
        _error = purchase.message ?? 'La compra no se pudo completar.';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _purchases?.cancel();
    billing.dispose();
    super.dispose();
  }
}
