import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../catalog/domain/catalog.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';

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
    return GameFrame(
      title: switch (stage) {
        TurnStage.answer => 'Responde $count',
        TurnStage.guess => 'Adivina $count',
        TurnStage.handoff => 'Cambio de jugador',
        TurnStage.reveal => 'Revisen las respuestas',
        TurnStage.completed || TurnStage.abandoned => 'Partida',
      },
      onBack: widget.onExit,
      progress: stage == TurnStage.answer || stage == TurnStage.guess
          ? game.round / game.total
          : null,
      footer: switch (stage) {
        TurnStage.answer || TurnStage.guess => _answerActions(),
        TurnStage.handoff => PillButton(
          label: 'Estoy listo',
          primary: true,
          onPressed: () => _change(game.acceptHandoff),
        ),
        TurnStage.reveal => _revealActions(game.reveal!),
        TurnStage.completed || TurnStage.abandoned => null,
      },
      child: switch (stage) {
        TurnStage.answer || TurnStage.guess => _question(game.question!),
        TurnStage.handoff => _handoff(),
        TurnStage.reveal => _reveal(game.reveal!),
        TurnStage.completed || TurnStage.abandoned => const SizedBox.shrink(),
      },
    );
  }

  Widget _answerActions() {
    final answering = game.stage == TurnStage.answer;
    final input = game.question is OpenQuestion ? _text.text : _choice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillButton(
          label: answering ? 'Enviar respuesta' : 'Confirmar predicción',
          icon: Icons.arrow_forward_rounded,
          primary: true,
          onPressed: input == null || input.trim().isEmpty
              ? null
              : () => _change(() {
                  if (game.submit(input)) _clearDraft();
                }),
        ),
        TextButton(
          onPressed: () => _change(() {
            _clearDraft();
            game.skip();
          }),
          child: const Text('Omitir pregunta'),
        ),
      ],
    );
  }

  Widget _question(CatalogQuestion question) {
    final answering = game.stage == TurnStage.answer;
    final player = answering ? game.subject : game.predictor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Semantics(
          header: true,
          child: Text(
            question.prompt,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          answering
              ? '$player, responde por ti.'
              : '$player, ¿qué crees que respondió ${game.subject}?',
          textAlign: TextAlign.center,
          style: const TextStyle(color: PillaraTokens.muted),
        ),
        const SizedBox(height: 24),
        if (question case MultipleChoiceQuestion(:final options))
          for (final (index, option) in options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Semantics(
                selected: _choice == option.id,
                child: PillButton(
                  label: option.label,
                  leadingLabel: index < 26
                      ? String.fromCharCode(65 + index)
                      : '${index + 1}',
                  primary: _choice == option.id,
                  onPressed: () => setState(() => _choice = option.id),
                ),
              ),
            )
        else
          TextField(
            controller: _text,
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

  Widget _handoff() => Padding(
    padding: const EdgeInsets.only(top: 84),
    child: Column(
      children: [
        const Icon(
          Icons.swap_horiz_rounded,
          size: 48,
          color: PillaraTokens.pink,
        ),
        const SizedBox(height: 20),
        Text(
          'Pásale el teléfono a ${game.player}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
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

  Widget _reveal(LocalReveal result) {
    final title = switch (result.correct) {
      true => '¡Coincidieron!',
      false => 'Esta vez no coincidieron',
      null => '¿Coincidieron?',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(fontSize: 35),
        ),
        const SizedBox(height: 12),
        Text(
          game.question!.prompt,
          textAlign: TextAlign.center,
          style: const TextStyle(color: PillaraTokens.muted),
        ),
        const SizedBox(height: 28),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _response('Respuesta de ${game.subject}', result.answer),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _response('Predicción de ${game.predictor}', result.guess),
            ),
          ],
        ),
        const SizedBox(height: 28),
        if (result.correct case final bool correct) ...[
          Icon(
            correct ? Icons.favorite_rounded : Icons.heart_broken_outlined,
            size: 43,
            color: PillaraTokens.pink,
          ),
          const SizedBox(height: 10),
          Text(
            correct
                ? '+1 punto para ${game.predictor}'
                : '0 puntos en este turno',
            textAlign: TextAlign.center,
          ),
        ] else
          Text(
            '${game.subject}, confirma si la predicción cuenta como acierto.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: PillaraTokens.muted),
          ),
      ],
    );
  }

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
      icon: Icons.arrow_forward_rounded,
      onPressed: () => _change(game.advance),
    );
  }

  Widget _response(String title, String value) => GlassCard(
    radius: 16,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: PillaraTokens.muted)),
          const SizedBox(height: 10),
          Text(value),
        ],
      ),
    ),
  );
}
