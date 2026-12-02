import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';

class GameResultsPage extends StatefulWidget {
  const GameResultsPage({
    required this.game,
    required this.onExit,
    required this.onRematch,
    this.saved,
    super.key,
  });
  final LocalGame game;
  final VoidCallback onExit;
  final VoidCallback onRematch;
  final Future<bool>? saved;

  @override
  State<GameResultsPage> createState() => _GameResultsPageState();
}

class _GameResultsPageState extends State<GameResultsPage> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    final competitive = game.mode == GameMode.competitive;
    final first = game.score(0);
    final second = game.score(1);
    final winner = !competitive || game.opportunities == 0 || first == second
        ? null
        : (first > second ? 0 : 1);
    return GameFrame(
      title: 'Resultados',
      onBack: widget.onExit,
      footer: Column(
        children: [
          PillButton(
            label: 'Revancha',
            icon: Icons.arrow_forward_rounded,
            primary: true,
            onPressed: widget.onRematch,
          ),
          const SizedBox(height: 10),
          PillButton(label: 'Volver a Inicio', onPressed: widget.onExit),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 36),
          Icon(
            winner == null
                ? Icons.favorite_border_rounded
                : Icons.emoji_events_outlined,
            size: 72,
            color: PillaraTokens.pink,
          ),
          const SizedBox(height: 18),
          Text(
            '¡Partida terminada!',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.displaySmall
                ?.copyWith(fontSize: 36),
          ),
          const SizedBox(height: 10),
          Text(
            switch (winner) {
              0 || 1 => '${game.name(winner!)} ganó la partida',
              _ when !competitive => 'Partida casual',
              _ when game.opportunities == 0 => 'Sin resultado competitivo',
              _ => 'Empate',
            },
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (competitive) ...[
            const SizedBox(height: 24),
            GlassCard(
              radius: 20,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var player = 0; player < 2; player++)
                      Expanded(
                        child: Column(
                          children: [
                            if (winner == player)
                              const Icon(
                                Icons.workspace_premium_outlined,
                                color: PillaraTokens.peach,
                              )
                            else if (winner != null)
                              const SizedBox(height: 24),
                            Text(
                              game.name(player),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              '${game.score(player)}',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              'de ${game.opportunities} ${game.opportunities == 1 ? 'acierto posible' : 'aciertos posibles'}',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            '${game.opportunities} ${game.opportunities == 1 ? 'ronda jugada' : 'rondas jugadas'} · ${game.skipped} ${game.skipped == 1 ? 'omitida' : 'omitidas'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: PillaraTokens.muted),
          ),
          if (game.opportunities > 0) ...[
            const SizedBox(height: 20),
            Semantics(
              expanded: _showDetails,
              child: PillButton(
                label: _showDetails ? 'Ocultar detalle' : 'Ver detalle',
                onPressed: () => setState(() => _showDetails = !_showDetails),
              ),
            ),
            if (_showDetails)
              for (final result in game.results)
                _roundDetails(context, game, result),
          ],
          if (widget.saved != null)
            FutureBuilder<bool>(
              future: widget.saved,
              builder: (context, snapshot) => snapshot.data == false
                  ? const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'No se pudo guardar esta partida en el historial.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  Widget _roundDetails(
    BuildContext context,
    LocalGame game,
    LocalRoundResult result,
  ) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: GlassCard(
      radius: 16,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                '${result.round}. ${result.prompt}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final (player, turn) in [result.first, result.second].indexed)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Respuesta de ${game.name(player)}: ${turn.answer}'),
                    Text(
                      'Predicción de ${game.name(1 - player)}: ${turn.guess}',
                      style: const TextStyle(color: PillaraTokens.muted),
                    ),
                    if (turn.correct case final bool correct)
                      Text(
                        correct ? 'Acierto · +1 punto' : 'No coincidió',
                        style: const TextStyle(color: PillaraTokens.pink),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
