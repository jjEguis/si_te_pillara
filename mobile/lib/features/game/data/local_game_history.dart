import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/local_game.dart';

class MatchSummary {
  const MatchSummary({
    required this.finishedAt,
    required this.mode,
    required this.firstScore,
    required this.secondScore,
    required this.rounds,
    required this.skipped,
    this.firstName,
    this.secondName,
    this.categoryTitle,
    this.questionKind,
  });

  final DateTime finishedAt;
  final GameMode mode;
  final int firstScore;
  final int secondScore;
  final int rounds;
  final int skipped;
  final String? firstName;
  final String? secondName;
  final String? categoryTitle;
  final QuestionKind? questionKind;

  static MatchSummary? fromJson(String value) {
    try {
      final data = jsonDecode(value);
      if (data case {
        'finishedAt': final String time,
        'mode': final String mode,
        'firstScore': final int first,
        'secondScore': final int second,
        'rounds': final int rounds,
        'skipped': final int skipped,
      }) {
        final date = DateTime.tryParse(time);
        final modes = GameMode.values.where((option) => option.name == mode);
        if (date != null &&
            modes.isNotEmpty &&
            rounds >= 0 &&
            skipped >= 0 &&
            first >= 0 &&
            first <= rounds &&
            second >= 0 &&
            second <= rounds) {
          return MatchSummary(
            finishedAt: date,
            mode: modes.first,
            firstScore: first,
            secondScore: second,
            rounds: rounds,
            skipped: skipped,
            firstName: switch (data['firstName']) {
              final String name when name.trim().isNotEmpty => name,
              _ => null,
            },
            secondName: switch (data['secondName']) {
              final String name when name.trim().isNotEmpty => name,
              _ => null,
            },
            categoryTitle: switch (data['categoryTitle']) {
              final String title when title.trim().isNotEmpty => title,
              _ => null,
            },
            questionKind: QuestionKind.values
                .where((kind) => kind.name == data['questionKind'])
                .firstOrNull,
          );
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  String toJson() => jsonEncode({
    'finishedAt': finishedAt.toIso8601String(),
    'mode': mode.name,
    'firstScore': firstScore,
    'secondScore': secondScore,
    'rounds': rounds,
    'skipped': skipped,
    if (firstName != null) 'firstName': firstName,
    if (secondName != null) 'secondName': secondName,
    if (categoryTitle != null) 'categoryTitle': categoryTitle,
    if (questionKind case final kind?) 'questionKind': kind.name,
  });
}

class LocalGameHistory {
  const LocalGameHistory();
  static const _key = 'local_match_history_v1';
  static const _limit = 30;

  Future<List<MatchSummary>> read() async {
    final preferences = await SharedPreferences.getInstance();
    return (preferences.getStringList(_key) ?? [])
        .map(MatchSummary.fromJson)
        .nonNulls
        .toList();
  }

  Future<bool> remember(LocalGame game, {DateTime? finishedAt}) async {
    if (game.stage != TurnStage.completed) return false;
    final summary = MatchSummary(
      finishedAt: (finishedAt ?? DateTime.now()).toUtc(),
      mode: game.mode,
      firstScore: game.score(0),
      secondScore: game.score(1),
      rounds: game.opportunities,
      skipped: game.skipped,
      firstName: game.name(0),
      secondName: game.name(1),
      categoryTitle: game.categoryTitle,
      questionKind: game.questionKind,
    );
    try {
      final preferences = await SharedPreferences.getInstance();
      final previous = preferences.getStringList(_key) ?? [];
      return await preferences.setStringList(_key, [
        summary.toJson(),
        ...previous.take(_limit - 1),
      ]);
    } catch (_) {
      return false;
    }
  }
}
