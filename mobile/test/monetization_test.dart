import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:si_te_pillara/features/catalog/domain/catalog.dart';
import 'package:si_te_pillara/features/monetization/data/billing_service.dart';
import 'package:si_te_pillara/features/monetization/data/entitlement_repository.dart';
import 'package:si_te_pillara/features/monetization/data/free_samples.dart';
import 'package:si_te_pillara/features/monetization/monetization_controller.dart';

class FakeApi implements EntitlementApi {
  Map<String, dynamic> response = {'premium': false};
  Object? error;
  int calls = 0;
  String? lastToken;

  @override
  Future<Map<String, dynamic>> entitlement() async {
    calls++;
    if (error case final Object failure) throw failure;
    return response;
  }

  @override
  Future<Map<String, dynamic>> verifyPurchase({
    required String productId,
    required String purchaseToken,
  }) async {
    lastToken = purchaseToken;
    if (error case final Object failure) throw failure;
    return response;
  }
}

class FakeSession implements SessionState {
  FakeSession(this.value);

  bool value;

  @override
  Future<bool> hasSession() async => value;
}

class FakeBilling implements BillingService {
  FakeBilling({this.isSupported = true, this.product});

  final bool isSupported;
  final BillingProduct? product;
  final events = StreamController<StorePurchase>.broadcast();
  final completed = <StorePurchase>[];
  bool bought = false, restored = false, disposed = false;

  @override
  Future<bool> available() async => isSupported;

  @override
  Stream<StorePurchase> get purchases => events.stream;

  @override
  Future<BillingProduct?> lifetimeProduct() async => product;

  @override
  Future<void> buyLifetime(BillingProduct product) async => bought = true;

  @override
  Future<void> restore() async => restored = true;

  @override
  Future<void> complete(StorePurchase purchase) async =>
      completed.add(purchase);

  @override
  void dispose() => disposed = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('FreeSamples', () {
    test('starts with the daily preview and consumes it', () async {
      final samples = FreeSamples();
      expect(await samples.remaining(CategoryId.trick), 4);
      expect(await samples.remaining(CategoryId.unfiltered), 3);
      expect(await samples.remaining(CategoryId.history), 0);

      await samples.consume(CategoryId.trick, 4);
      expect(await samples.remaining(CategoryId.trick), 0);
      expect(await samples.remaining(CategoryId.unfiltered), 3);
    });

    test('resets on a new day', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'pillara.premium.samples',
        '{"date":"2000-01-01","used":{"trick":4}}',
      );
      expect(await FreeSamples().remaining(CategoryId.trick), 4);
    });

    test('ignores corrupt data', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pillara.premium.samples', 'not json');
      expect(await FreeSamples().remaining(CategoryId.trick), 4);
    });
  });

  group('EntitlementRepository', () {
    test('caches the entitlement and keeps it offline', () async {
      final api = FakeApi()..response = {'premium': true};
      final repository = EntitlementRepository(api);
      expect((await repository.refresh()).premium, isTrue);

      api.error = StateError('offline');
      expect((await repository.refresh()).premium, isTrue);

      final restored = EntitlementRepository(api);
      expect((await restored.load()).premium, isTrue);
    });

    test('clear removes the cached copy', () async {
      final api = FakeApi()..response = {'premium': true};
      final repository = EntitlementRepository(api);
      await repository.refresh();
      await repository.clear();
      expect((await EntitlementRepository(api).load()).premium, isFalse);
    });
  });

  group('MonetizationController', () {
    MonetizationController build({
      FakeApi? api,
      FakeBilling? billing,
      FakeSession? session,
    }) => MonetizationController(
      entitlements: EntitlementRepository(api ?? FakeApi()),
      billing: billing ?? FakeBilling(),
      session: session ?? FakeSession(true),
    );

    test('loads the entitlement when there is a session', () async {
      final api = FakeApi()..response = {'premium': true};
      final controller = build(api: api);
      await controller.initialize();
      expect(controller.premium.premium, isTrue);
      expect(controller.signedIn, isTrue);
      expect(controller.supported, isTrue);
    });

    test('drops the entitlement without a session', () async {
      final api = FakeApi()..response = {'premium': true};
      final controller = build(api: api, session: FakeSession(false));
      await controller.initialize();
      expect(controller.premium.premium, isFalse);
      expect(controller.signedIn, isFalse);
    });

    test('verifies a purchase and completes it', () async {
      final api = FakeApi()..response = {'premium': true};
      final billing = FakeBilling(
        product: const BillingProduct(
          id: 'premium_lifetime',
          title: 'Premium',
          description: 'Sin anuncios',
          price: '\$10',
        ),
      );
      final controller = build(api: api, billing: billing);
      await controller.initialize();
      billing.events.add(
        const StorePurchase(
          state: StorePurchaseState.purchased,
          productId: 'premium_lifetime',
          token: 'tok-1',
        ),
      );
      await pumpEventQueue();
      expect(api.lastToken, 'tok-1');
      expect(controller.premium.premium, isTrue);
      expect(billing.completed.single.token, 'tok-1');
      expect(controller.busy, isFalse);
    });

    test('keeps an unverified purchase pending and reports it', () async {
      final api = FakeApi()..error = StateError('offline');
      final billing = FakeBilling(
        product: const BillingProduct(
          id: 'premium_lifetime',
          title: 'Premium',
          description: 'Sin anuncios',
          price: '\$10',
        ),
      );
      final controller = build(api: api, billing: billing);
      await controller.initialize();
      billing.events.add(
        const StorePurchase(
          state: StorePurchaseState.purchased,
          productId: 'premium_lifetime',
          token: 'tok-1',
        ),
      );
      await pumpEventQueue();
      expect(controller.premium.premium, isFalse);
      expect(billing.completed, isEmpty);
      expect(controller.error, isNotNull);
    });

    test('requires a session to buy', () async {
      final billing = FakeBilling(
        product: const BillingProduct(
          id: 'premium_lifetime',
          title: 'Premium',
          description: 'Sin anuncios',
          price: '\$10',
        ),
      );
      final controller = build(billing: billing, session: FakeSession(false));
      await controller.initialize();
      await controller.buy();
      expect(billing.bought, isFalse);
      expect(controller.error, contains('Inicia sesión'));
    });

    test('works without billing support', () async {
      final controller = build(billing: FakeBilling(isSupported: false));
      await controller.initialize();
      expect(controller.supported, isFalse);
      expect(controller.lifetime, isNull);
    });

    test('disposes the billing service', () async {
      final billing = FakeBilling();
      final controller = build(billing: billing);
      await controller.initialize();
      controller.dispose();
      expect(billing.disposed, isTrue);
    });
  });
}
