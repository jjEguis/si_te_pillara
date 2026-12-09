import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/catalog.dart';

class AssetCatalogRepository implements CatalogRepository {
  AssetCatalogRepository({AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  Future<Map<String, dynamic>> _load(String name) async =>
      jsonDecode(await _bundle.loadString('assets/catalog/$name.json'))
          as Map<String, dynamic>;

  @override
  Future<List<GameCategory>> loadCategories() async {
    final data = await _load('categories');
    return List.unmodifiable(
      (data['categories'] as List<dynamic>).cast<Map<String, dynamic>>().map(
        (category) => GameCategory(
          id: CategoryId.values.byName(category['id'] as String),
          title: category['title'] as String,
          description: category['description'] as String,
          filters: Set.unmodifiable(
            (category['filters'] as List<dynamic>).cast<String>().map(
              CategoryFilter.values.byName,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Future<List<CatalogQuestion>> loadQuestions(CategoryId category) async {
    final data = await _load(category.name);
    return List.unmodifiable(
      (data['questions'] as List<dynamic>).cast<Map<String, dynamic>>().map(
        (question) => switch (question) {
          {
            'type': 'open',
            'id': final String id,
            'prompt': final String prompt,
          } =>
            OpenQuestion(id: id, prompt: prompt),
          {
            'type': 'multiple',
            'id': final String id,
            'prompt': final String prompt,
            'options': final List<dynamic> options,
          } =>
            MultipleChoiceQuestion(
              id: id,
              prompt: prompt,
              predictionPrompt: question['predictionPrompt'] as String?,
              options: List.unmodifiable(
                options.cast<Map<String, dynamic>>().map(
                  (option) => QuestionOption(
                    id: option['id'] as String,
                    label: option['label'] as String,
                  ),
                ),
              ),
            ),
          _ => throw const FormatException('Formato de pregunta desconocido'),
        },
      ),
    );
  }
}
