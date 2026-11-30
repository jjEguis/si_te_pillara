import '../../catalog/domain/catalog.dart';

enum GameMode { competitive, casual }

enum QuestionKind {
  mixed('Mixto'),
  multiple('Selección múltiple'),
  open('Abierta');

  const QuestionKind(this.label);
  final String label;
}

enum TurnStage { answer, handoff, guess, reveal, completed, abandoned }

const roundCounts = [5, 10, 15];
const answerLimit = 120;

List<CatalogQuestion> selectQuestions(
  List<CatalogQuestion> catalog,
  QuestionKind kind,
  int count,
) {
  final open = catalog.whereType<OpenQuestion>().toList();
  final multiple = catalog.whereType<MultipleChoiceQuestion>().toList();
  return switch (kind) {
    QuestionKind.open => open.take(count).toList(),
    QuestionKind.multiple => multiple.take(count).toList(),
    QuestionKind.mixed when open.isEmpty || multiple.isEmpty => [],
    QuestionKind.mixed => [
      for (
        var index = 0;
        index < open.length || index < multiple.length;
        index++
      ) ...[
        if (index < multiple.length) multiple[index],
        if (index < open.length) open[index],
      ],
    ].take(count).toList(),
  };
}

class LocalGame {
  LocalGame({
    required this.first,
    required this.second,
    required this.mode,
    required List<CatalogQuestion> questions,
  }) : _questions = List.unmodifiable(questions) {
    if (_questions.isEmpty) {
      throw ArgumentError('La partida requiere preguntas.');
    }
  }

  final String first;
  final String second;
  final GameMode mode;
  final List<CatalogQuestion> _questions;
  final _score = [0, 0];
  int _index = 0;
  int _subject = 0;
  int _skipped = 0;
  bool _firstScored = false;
  String? _answer;
  String? _guess;
  bool? _correct;
  TurnStage _stage = TurnStage.answer;

  TurnStage get stage => _stage;
  int get round => _index + 1;
  int get total => _questions.length;
  int get skipped => _skipped;
  int get opportunities =>
      _stage == TurnStage.completed ? total - skipped : _index - skipped;
  bool get active =>
      _stage != TurnStage.completed && _stage != TurnStage.abandoned;

  String name(int player) => player == 0 ? first : second;
  int score(int player) => _score[player];
  String get subject => name(_subject);
  String get predictor => name(1 - _subject);
  CatalogQuestion get _question => _questions[_index];
  CatalogQuestion? get question =>
      active && _stage != TurnStage.handoff ? _question : null;

  ({String answer, String guess, bool? correct})? get reveal =>
      _stage == TurnStage.reveal
      ? (answer: _label(_answer!), guess: _label(_guess!), correct: _correct)
      : null;

  String _label(String value) => switch (_question) {
    MultipleChoiceQuestion(:final options) =>
      options.firstWhere((option) => option.id == value).label,
    OpenQuestion() => value,
  };

  bool submit(String input) {
    if (_stage != TurnStage.answer && _stage != TurnStage.guess) return false;
    final value = input.trim();
    final valid = switch (_question) {
      MultipleChoiceQuestion(:final options) => options.any(
        (option) => option.id == value,
      ),
      OpenQuestion() => value.isNotEmpty,
    };
    if (!valid) return false;
    if (_stage == TurnStage.answer) {
      _answer = value;
      _stage = TurnStage.handoff;
    } else {
      _guess = value;
      if (mode == GameMode.competitive && _question is MultipleChoiceQuestion) {
        _correct = _answer == value;
      }
      _stage = TurnStage.reveal;
    }
    return true;
  }

  void acceptHandoff() {
    if (_stage == TurnStage.handoff) _stage = TurnStage.guess;
  }

  void judge(bool correct) {
    if (_stage == TurnStage.reveal &&
        mode == GameMode.competitive &&
        _question is OpenQuestion &&
        _correct == null) {
      _correct = correct;
    }
  }

  void advance() {
    if (_stage != TurnStage.reveal ||
        (mode == GameMode.competitive && _correct == null)) {
      return;
    }
    if (_correct == true) _score[1 - _subject]++;
    if (_subject == 0) {
      _firstScored = _correct == true;
      _subject = 1;
      _clearTurn();
    } else {
      _nextRound();
    }
  }

  void skip() {
    if (_stage != TurnStage.answer && _stage != TurnStage.guess) return;
    if (_firstScored) _score[1]--;
    _skipped++;
    _nextRound();
  }

  void _nextRound() {
    _index++;
    _subject = 0;
    _firstScored = false;
    _clearTurn();
    if (_index == total) _stage = TurnStage.completed;
  }

  void _clearTurn() {
    _answer = null;
    _guess = null;
    _correct = null;
    _stage = TurnStage.answer;
  }

  void abandon() {
    if (!active) return;
    _clearTurn();
    _stage = TurnStage.abandoned;
  }

  LocalGame rematch() => LocalGame(
    first: first,
    second: second,
    mode: mode,
    questions: _questions,
  );
}
