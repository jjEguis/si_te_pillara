import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../online/data/online.dart';
import '../domain/premium.dart';

/// Contrato mínimo con la API de entitlements para poder probarlo con fakes.
abstract interface class EntitlementApi {
  Future<Map<String, dynamic>> entitlement();

  Future<Map<String, dynamic>> verifyPurchase({
    required String productId,
    required String purchaseToken,
  });
}

class OnlineEntitlementApi implements EntitlementApi {
  OnlineEntitlementApi(this._online);

  final OnlineRepository _online;

  @override
  Future<Map<String, dynamic>> entitlement() => _online.entitlement();

  @override
  Future<Map<String, dynamic>> verifyPurchase({
    required String productId,
    required String purchaseToken,
  }) => _online.verifyPurchase(
    productId: productId,
    purchaseToken: purchaseToken,
  );
}

abstract interface class SessionState {
  Future<bool> hasSession();
}

class OnlineSessionState implements SessionState {
  OnlineSessionState(this._online);

  final OnlineRepository _online;

  @override
  Future<bool> hasSession() => _online.hasSession();
}

class EntitlementRepository {
  EntitlementRepository(this._api, {SharedPreferences? preferences})
    // ignore: prefer_initializing_formals
    : _preferences = preferences;
  static const _cacheKey = 'pillara.premium.status';

  final EntitlementApi _api;
  SharedPreferences? _preferences;
  PremiumStatus _status = const PremiumStatus();

  PremiumStatus get status => _status;

  Future<SharedPreferences> get _prefs async =>
      _preferences ??= await SharedPreferences.getInstance();

  Future<PremiumStatus> load() async {
    final saved = (await _prefs).getString(_cacheKey);
    if (saved != null) {
      try {
        _status = PremiumStatus.fromJson(
          jsonDecode(saved) as Map<String, dynamic>,
        );
      } catch (_) {
        // Una copia corrupta se descarta y se vuelve a consultar al servidor.
      }
    }
    return _status;
  }

  /// Revalida contra el servidor; si no hay red se conserva la copia local.
  Future<PremiumStatus> refresh() async {
    try {
      _status = PremiumStatus.fromJson(await _api.entitlement());
      await _save();
    } catch (_) {
      // Sin conexión o sin sesión: el entitlement cacheado sigue valiendo.
    }
    return _status;
  }

  Future<PremiumStatus> verify({
    required String productId,
    required String purchaseToken,
  }) async {
    _status = PremiumStatus.fromJson(
      await _api.verifyPurchase(
        productId: productId,
        purchaseToken: purchaseToken,
      ),
    );
    await _save();
    return _status;
  }

  Future<void> clear() async {
    _status = const PremiumStatus();
    await (await _prefs).remove(_cacheKey);
  }

  Future<void> _save() async =>
      (await _prefs).setString(_cacheKey, jsonEncode(_status.toJson()));
}
