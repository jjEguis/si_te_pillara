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

const roundCount = 10;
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

typedef LocalReveal = ({String answer, String guess, bool? correct});

typedef LocalRoundResult = ({
  String prompt,
  int round,
  LocalReveal first,
  LocalReveal second,
});

enum _Block {
  answerFirst(TurnStage.answer, 0),
  answerSecond(TurnStage.answer, 1),
  predictFirst(TurnStage.guess, 0),
  predictSecond(TurnStage.guess, 1),
  reviewFirst(TurnStage.reveal, 0),
  reviewSecond(TurnStage.reveal, 1);

  const _Block(this.stage, this.player);
  final TurnStage stage;
  final int player;
}

class _LocalRound {
  _LocalRound(this.question);

  final CatalogQuestion question;
  final answers = List<String?>.filled(2, null);
  final guesses = List<String?>.filled(2, null);
  final correct = List<bool?>.filled(2, null);
  bool omitted = false;

  LocalReveal reveal(int subject, String Function(String) render) => (
    answer: _label(answers[subject]!, render),
    guess: _label(guesses[subject]!, render),
    correct: correct[subject],
  );

  String _label(String value, String Function(String) render) =>
      switch (question) {
        MultipleChoiceQuestion(:final options) => render(
          options.firstWhere((option) => option.id == value).label,
        ),
        OpenQuestion() => value,
      };

  void clear() {
    answers.fillRange(0, 2, null);
    guesses.fillRange(0, 2, null);
    correct.fillRange(0, 2, null);
  }
}

class LocalGame {
  LocalGame({
    required this.first,
    required this.second,
    required this.mode,
    required List<CatalogQuestion> questions,
    this.categoryTitle,
    this.questionKind,
  }) : _rounds = questions.map(_LocalRound.new).toList() {
    if (_rounds.isEmpty) {
      throw ArgumentError('La partida requiere preguntas.');
    }
  }

  final String first;
  final String second;
  final GameMode mode;
  final String? categoryTitle;
  final QuestionKind? questionKind;
  final List<_LocalRound> _rounds;
  var _index = 0;
  var _block = _Block.answerFirst;
  var _stage = TurnStage.answer;

  TurnStage get stage => _stage;
  TurnStage get nextStage => _block.stage;
  int get round => _index + 1;
  int get total => _rounds.length;
  int get skipped => _rounds.where((item) => item.omitted).length;
  int get opportunities => total - skipped;
  bool get active =>
      _stage != TurnStage.completed && _stage != TurnStage.abandoned;

  String name(int player) => player == 0 ? first : second;
  int score(int player) => _stage == TurnStage.completed
      ? _rounds
            .where((item) => !item.omitted && item.correct[1 - player] == true)
            .length
      : 0;
  String get player => name(_block.player);
  int get _subject =>
      _block.stage == TurnStage.guess ? 1 - _block.player : _block.player;
  String get subject => name(_subject);
  String get predictor => name(1 - _subject);
  _LocalRound get _current => _rounds[_index];
  CatalogQuestion? get question =>
      active && _stage != TurnStage.handoff ? _current.question : null;

  String? get prompt {
    final current = question;
    if (current == null) return null;
    final template = _stage == TurnStage.guess
        ? current.predictionPrompt ?? current.prompt
        : current.prompt;
    return _renderFor(template, _subject);
  }

  String optionLabel(QuestionOption option) =>
      _renderFor(option.label, _subject);

  String _renderFor(String template, int respondent) => renderQuestionText(
    template,
    respondent: name(respondent),
    otherPlayer: name(1 - respondent),
  );

  LocalReveal? get reveal => _stage == TurnStage.reveal
      ? _current.reveal(_subject, (template) => _renderFor(template, _subject))
      : null;

  List<LocalRoundResult> get results => _stage == TurnStage.completed
      ? [
          for (final (index, item) in _rounds.indexed)
            if (!item.omitted)
              (
                prompt: item.question.prompt,
                round: index + 1,
                first: item.reveal(0, (template) => _renderFor(template, 0)),
                second: item.reveal(1, (template) => _renderFor(template, 1)),
              ),
        ]
      : [];

  bool submit(String input) {
    if (_stage != TurnStage.answer && _stage != TurnStage.guess) return false;
    final value = input.trim();
    final valid = switch (_current.question) {
      MultipleChoiceQuestion(:final options) => options.any(
        (option) => option.id == value,
      ),
      OpenQuestion() => value.isNotEmpty,
    };
    if (!valid) return false;
    if (_stage == TurnStage.answer) {
      _current.answers[_subject] = value;
    } else {
      _current.guesses[_subject] = value;
      if (mode == GameMode.competitive &&
          _current.question is MultipleChoiceQuestion) {
        _current.correct[_subject] = _current.answers[_subject] == value;
      }
    }
    _nextQuestion();
    return true;
  }

  void acceptHandoff() {
    if (_stage == TurnStage.handoff) _stage = _block.stage;
  }

  void judge(bool correct) {
    if (_stage == TurnStage.reveal && _current.correct[_subject] == null) {
      _current.correct[_subject] = correct;
    }
  }

  void advance() {
    if (_stage == TurnStage.reveal && _current.correct[_subject] != null) {
      _nextQuestion();
    }
  }

  void skip() {
    if (_stage != TurnStage.answer && _stage != TurnStage.guess) return;
    _current.omitted = true;
    _current.clear();
    _nextQuestion();
  }

  void _nextQuestion() {
    final previousBlock = _block;
    var start = _index + 1;
    for (final block in _Block.values.skip(previousBlock.index)) {
      _block = block;
      final review = block.stage == TurnStage.reveal;
      if (review && mode == GameMode.casual) break;
      final next = _rounds.indexWhere(
        (item) => !item.omitted && (!review || item.question is OpenQuestion),
        start,
      );
      if (next >= 0) {
        _index = next;
        _stage = block == previousBlock ? block.stage : TurnStage.handoff;
        return;
      }
      start = 0;
    }
    _stage = TurnStage.completed;
  }

  void abandon() {
    if (!active) return;
    for (final item in _rounds) {
      item.clear();
    }
    _stage = TurnStage.abandoned;
  }

  LocalGame rematch() => LocalGame(
    first: first,
    second: second,
    mode: mode,
    questions: _rounds.map((item) => item.question).toList(),
    categoryTitle: categoryTitle,
    questionKind: questionKind,
  );
}
