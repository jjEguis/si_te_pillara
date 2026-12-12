import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../catalog/domain/catalog.dart';
import '../domain/premium_categories.dart';

/// Cuenta las preguntas de muestra que quedan hoy por categoría premium.
/// Se reinicia a medianoche local.
class FreeSamples {
  FreeSamples([this._preferences]);

  static const _key = 'pillara.premium.samples';

  final SharedPreferences? _preferences;
  SharedPreferences? _resolved;

  Future<SharedPreferences> get _prefs async =>
      _resolved ??= _preferences ?? await SharedPreferences.getInstance();

  Future<int> remaining(CategoryId category) async {
    final used = await _used(category);
    final left = category.dailyPreview - used;
    return left < 0 ? 0 : left;
  }

  Future<void> consume(CategoryId category, int count) async {
    final prefs = await _prefs;
    final used = await _used(category) + count;
    await prefs.setString(
      _key,
      jsonEncode({
        'date': _today,
        'used': {...?await _usedMap(), category.name: used},
      }),
    );
  }

  Future<int> _used(CategoryId category) async =>
      ((await _usedMap())?[category.name] as int?) ?? 0;

  Future<Map<String, dynamic>?> _usedMap() async {
    final raw = (await _prefs).getString(_key);
    if (raw == null) return null;
    try {
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      if (saved['date'] != _today) return null;
      return (saved['used'] as Map?)?.cast<String, dynamic>();
    } catch (_) {
      return null;
    }
  }

  String get _today {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    return '${now.year}-$month-$day';
  }
}
