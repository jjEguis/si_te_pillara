import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../catalog/domain/catalog.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';
import 'game_preparation.dart';
import 'game_question.dart';
import 'game_reveal.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';
import 'package:si_te_pillara/shared/widgets/romantic_chrome_art.dart';

class LocalGamePage extends StatefulWidget {
  const LocalGamePage({
    required this.game,
    required this.onExit,
    required this.onFinish,
    super.key,
  });
  final LocalGame game;
  final VoidCallback onExit;
  final VoidCallback onFinish;

  @override
  State<LocalGamePage> createState() => _LocalGamePageState();
}

class _LocalGamePageState extends State<LocalGamePage> {
  final _text = TextEditingController();
  String? _choice;

  LocalGame get game => widget.game;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _change(VoidCallback action) {
    if (!game.active) return;
    setState(action);
    if (game.stage == TurnStage.completed) widget.onFinish();
  }

  void _clearDraft() {
    FocusScope.of(context).unfocus();
    _text.clear();
    _choice = null;
  }

  @override
  Widget build(BuildContext context) {
    final count = '${game.round} de ${game.total}';
    final stage = game.stage;
    final frame = GameFrame(
      title: switch (stage) {
        TurnStage.answer => 'Responde $count',
        TurnStage.guess => 'Adivina $count',
        TurnStage.handoff => 'Cambio de jugador',
        TurnStage.reveal => 'Revisen las respuestas',
        TurnStage.completed || TurnStage.abandoned => 'Partida',
      },
      onBack: widget.onExit,
      subtitle: switch (stage) {
        TurnStage.answer ||
        TurnStage.guess ||
        TurnStage.reveal => game.categoryTitle,
        _ => null,
      },
      progress: stage == TurnStage.answer || stage == TurnStage.guess
          ? game.round / game.total
          : null,
      steps: game.total,
      progressGroup: stage,
      footer: switch (stage) {
        TurnStage.answer || TurnStage.guess => _answerActions(),
        TurnStage.handoff => PillButton(
          label: game.startsGuessing ? 'Vamos a adivinar' : 'Estoy listo',
          primary: true,
          onPressed: () => _change(game.acceptHandoff),
        ),
        TurnStage.reveal => _revealActions(game.reveal!),
        TurnStage.completed || TurnStage.abandoned => null,
      },
      child: switch (stage) {
        TurnStage.answer || TurnStage.guess => QuestionEntrance(
          identity: (stage, game.round, game.question!.id),
          child: _question(game.question!),
        ),
        TurnStage.handoff => _handoff(),
        TurnStage.reveal => _reveal(game.reveal!),
        TurnStage.completed || TurnStage.abandoned => const SizedBox.shrink(),
      },
    );
    if (game.question is MultipleChoiceQuestion) {
      return GamePreparation(onBack: widget.onExit, child: frame);
    }
    return frame;
  }

  Widget _answerActions() {
    final turn = (game.stage, game.round);
    final answering = turn.$1 == TurnStage.answer;
    final input = game.question is OpenQuestion ? _text.text : _choice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillButton(
          label: answering ? 'Enviar respuesta' : 'Confirmar predicción',
          icon: PillaraIcons.arrowRight,
          primary: true,
          onPressed: input == null || input.trim().isEmpty
              ? null
              : () {
                  if (turn != (game.stage, game.round)) return;
                  _change(() {
                    if (game.submit(input)) _clearDraft();
                  });
                },
        ),
      ],
    );
  }

  Widget _question(CatalogQuestion question) {
    final answering = game.stage == TurnStage.answer;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        QuestionPrompt(game.prompt!),
        const SizedBox(height: 24),
        if (question case MultipleChoiceQuestion(:final options))
          QuestionOptions(
            options: options.map(
              (option) => (id: option.id, label: game.optionLabel(option)),
            ),
            selected: _choice,
            onSelect: (choice) => setState(() => _choice = choice),
          )
        else
          TextField(
            controller: _text,
            autofillHints: null,
            minLines: 4,
            maxLines: 7,
            maxLength: answerLimit,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.multiline,
            decoration:
                gameField(
                  answering ? 'Tu respuesta' : 'Tu predicción',
                  hint: 'Escribe aquí…',
                ).copyWith(
                  alignLabelWithHint: true,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                ),
            onChanged: (_) => setState(() {}),
          ),
      ],
    );
  }

  Widget _handoff() {
    if (game.startsGuessing) {
      return Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          children: [
            const RomanticChromeArtView(
              RomanticChromeArt.successHearts,
              height: 150,
            ),
            const SizedBox(height: 18),
            Text(
              'Pásale el teléfono a ${game.player}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: PillaraTokens.muted),
            ),
            const SizedBox(height: 8),
            Text(
              'Ahora adivina qué respondió ${game.subject}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall
                  ?.copyWith(fontSize: 31),
            ),
            const SizedBox(height: 12),
            const Text(
              'Hora de descubrir qué tan conectados están.',
              textAlign: TextAlign.center,
              style: TextStyle(color: PillaraTokens.muted),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 84),
      child: Column(
        children: [
          const Icon(
            PillaraIcons.lock,
            size: 48,
            color: PillaraTokens.pink,
          ),
          const SizedBox(height: 20),
          Text(
            'Pásale el teléfono a ${game.player}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall
                ?.copyWith(fontSize: 32),
          ),
          const SizedBox(height: 12),
          Text(
            switch (game.nextStage) {
              TurnStage.answer => 'Te toca responder sobre ti.',
              TurnStage.guess => 'Te toca adivinar qué respondió tu pareja.',
              _ => 'Te toca revisar lo que adivinó tu pareja.',
            },
            textAlign: TextAlign.center,
            style: const TextStyle(color: PillaraTokens.muted),
          ),
        ],
      ),
    );
  }

  Widget _reveal(LocalReveal result) => GameReveal(
    key: ValueKey((game.round, game.player)),
    prompt: game.prompt!,
    prediction: (label: 'Predicción de ${game.predictor}', value: result.guess),
    answer: (label: 'Respuesta de ${game.subject}', value: result.answer),
    correct: result.correct,
    points: result.correct == true ? '+1 punto para ${game.predictor}' : null,
    message: switch (result.correct) {
      true => null,
      false => '0 puntos en este turno',
      null => '${game.subject}, confirma si la predicción cuenta como acierto.',
    },
  );

  Widget _revealActions(LocalReveal result) {
    if (result.correct == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PillButton(
            label: 'Sí, cuenta como acierto',
            primary: true,
            onPressed: () => _change(() => game.judge(true)),
          ),
          const SizedBox(height: 8),
          PillButton(
            label: 'No coincidió',
            onPressed: () => _change(() => game.judge(false)),
          ),
        ],
      );
    }
    return PillButton(
      label: 'Continuar',
      primary: true,
      icon: PillaraIcons.arrowRight,
      onPressed: () => _change(game.advance),
    );
  }
}
