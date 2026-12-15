import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

const lifetimeProductId = 'premium_lifetime';

class BillingProduct {
  const BillingProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
  });

  final String id;
  final String title;
  final String description;
  final String price;
}

enum StorePurchaseState { pending, purchased, restored, canceled, error }

class StorePurchase {
  const StorePurchase({
    required this.state,
    required this.productId,
    required this.token,
    this.message,
  });

  final StorePurchaseState state;
  final String productId;
  final String token;
  final String? message;
}

abstract interface class BillingService {
  Future<bool> available();

  Stream<StorePurchase> get purchases;

  Future<BillingProduct?> lifetimeProduct();

  Future<void> buyLifetime(BillingProduct product);

  Future<void> restore();

  Future<void> complete(StorePurchase purchase);

  void dispose();
}

BillingService createBillingService() =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android
    ? PlayBillingService()
    : const UnsupportedBillingService();

class UnsupportedBillingService implements BillingService {
  const UnsupportedBillingService();

  @override
  Future<bool> available() async => false;

  @override
  Stream<StorePurchase> get purchases => const Stream.empty();

  @override
  Future<BillingProduct?> lifetimeProduct() async => null;

  @override
  Future<void> buyLifetime(BillingProduct product) async {}

  @override
  Future<void> restore() async {}

  @override
  Future<void> complete(StorePurchase purchase) async {}

  @override
  void dispose() {}
}

/// Google Play Billing a través del plugin oficial de Flutter.
class PlayBillingService implements BillingService {
  PlayBillingService({InAppPurchase? store})
    : _store = store ?? InAppPurchase.instance;

  final InAppPurchase _store;
  final _controller = StreamController<StorePurchase>.broadcast();
  final _pending = <String, PurchaseDetails>{};
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  bool _listening = false;

  @override
  Future<bool> available() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      if (!await _store.isAvailable()) return false;
    } catch (_) {
      return false;
    }
    if (!_listening) {
      _listening = true;
      _subscription = _store.purchaseStream.listen(_onPurchases);
    }
    return true;
  }

  @override
  Stream<StorePurchase> get purchases => _controller.stream;

  @override
  Future<BillingProduct?> lifetimeProduct() async {
    final response = await _store.queryProductDetails({lifetimeProductId});
    if (response.error != null) {
      throw StateError(response.error!.message);
    }
    final detail = response.productDetails.firstOrNull;
    if (detail == null) return null;
    return BillingProduct(
      id: detail.id,
      title: detail.title,
      description: detail.description,
      price: detail.price,
    );
  }

  @override
  Future<void> buyLifetime(BillingProduct product) async {
    final response = await _store.queryProductDetails({product.id});
    final detail = response.productDetails.firstOrNull;
    if (detail == null) {
      throw StateError('El producto no está disponible en Google Play.');
    }
    await _store.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: detail),
    );
  }

  @override
  Future<void> restore() => _store.restorePurchases();

  @override
  Future<void> complete(StorePurchase purchase) async {
    final details = _pending.remove(purchase.token);
    if (details != null && details.pendingCompletePurchase) {
      await _store.completePurchase(details);
    }
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final details in purchases) {
      final token = details.verificationData.serverVerificationData;
      if (details.status == PurchaseStatus.purchased ||
          details.status == PurchaseStatus.restored) {
        _pending[token] = details;
      }
      _controller.add(
        StorePurchase(
          state: switch (details.status) {
            PurchaseStatus.pending => StorePurchaseState.pending,
            PurchaseStatus.purchased => StorePurchaseState.purchased,
            PurchaseStatus.restored => StorePurchaseState.restored,
            PurchaseStatus.canceled => StorePurchaseState.canceled,
            PurchaseStatus.error => StorePurchaseState.error,
          },
          productId: details.productID,
          token: token,
          message: details.error?.message,
        ),
      );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _controller.close();
  }
}
