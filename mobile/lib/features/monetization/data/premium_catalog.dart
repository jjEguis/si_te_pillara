import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../catalog/domain/catalog.dart';
import '../../online/data/online.dart';

typedef LoadedCatalog = ({List<CatalogQuestion> questions, bool preview});

class PremiumRequired implements Exception {
  const PremiumRequired();
}

/// Catálogo premium desde la API, con copia local para jugar sin conexión
/// después de la primera carga autorizada.
class PremiumCatalog {
  PremiumCatalog(this._online, {SharedPreferences? preferences})
    // ignore: prefer_initializing_formals
    : _preferences = preferences;

  final OnlineRepository _online;
  final SharedPreferences? _preferences;
  SharedPreferences? _resolved;

  Future<SharedPreferences> get _prefs async =>
      _resolved ??= _preferences ?? await SharedPreferences.getInstance();

  Future<LoadedCatalog> load(
    CategoryId category, {
    required bool premium,
  }) async {
    final key =
        'pillara.catalog.${category.name}.${premium ? 'full' : 'preview'}';
    try {
      final data = premium
          ? await _online.myCatalog(category)
          : await _online.publicCatalog(category);
      await (await _prefs).setString(key, jsonEncode(data));
      return _parse(data);
    } catch (_) {
      final saved = (await _prefs).getString(key);
      if (saved == null) rethrow;
      return _parse(jsonDecode(saved) as Map<String, dynamic>);
    }
  }

  LoadedCatalog _parse(Map<String, dynamic> data) => (
    questions: parseCatalogQuestions(data),
    preview: data['preview'] == true,
  );
}

List<CatalogQuestion> parseCatalogQuestions(Map<String, dynamic> data) => [
  for (final question
      in (data['questions'] as List).cast<Map<String, dynamic>>())
    if (question case {
      'type': 'open',
      'id': final String id,
      'prompt': final String prompt,
    })
      OpenQuestion(id: id, prompt: prompt)
    else
      MultipleChoiceQuestion(
        id: question['id'] as String,
        prompt: question['prompt'] as String,
        predictionPrompt: question['predictionPrompt'] as String?,
        options: [
          for (final option
              in (question['options'] as List? ?? const [])
                  .cast<Map<String, dynamic>>())
            QuestionOption(
              id: option['id'] as String,
              label: option['label'] as String,
            ),
        ],
      ),
];
