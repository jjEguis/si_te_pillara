import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/romantic_chrome_art.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';
import 'game_reveal.dart';
import 'game_scoreboard.dart';

import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

class GameResultsPage extends StatefulWidget {
  const GameResultsPage({
    required this.game,
    required this.onExit,
    required this.onRematch,
    required this.onStatistics,
    this.saved,
    super.key,
  });
  final LocalGame game;
  final VoidCallback onExit, onStatistics;
  final VoidCallback onRematch;
  final Future<bool>? saved;

  @override
  State<GameResultsPage> createState() => _GameResultsPageState();
}

class _GameResultsPageState extends State<GameResultsPage> {
  bool _showDetails = false;
  int _viewer = 0;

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
      subtitle: game.categoryTitle,
      adaptiveHeader: true,
      onBack: widget.onExit,
      footer: Column(
        children: [
          PillButton(
            label: 'Jugar de nuevo',
            icon: PillaraIcons.arrowRight,
            primary: true,
            onPressed: widget.onRematch,
          ),
          const SizedBox(height: 10),
          PillButton(
            label: 'Ver estadísticas',
            icon: PillaraIcons.chartBar,
            onPressed: widget.onStatistics,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ResultsArt(winner: winner),
          const SizedBox(height: 10),
          GameScoreboard(
            players: [
              (name: game.first, score: first),
              (name: game.second, score: second),
            ],
            competitive: competitive,
            opportunities: game.opportunities,
            winner: winner,
          ),
          const SizedBox(height: 20),
          Text(
            '${game.opportunities} ${game.opportunities == 1 ? 'ronda jugada' : 'rondas jugadas'}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: PillaraTokens.muted),
          ),
          if (game.opportunities > 0) ...[
            const SizedBox(height: 8),
            Center(
              child: Semantics(
                expanded: _showDetails,
                child: TextButton(
                  onPressed: () => setState(() => _showDetails = !_showDetails),
                  child: Text(_showDetails ? 'Ocultar detalle' : 'Ver detalle'),
                ),
              ),
            ),
            if (_showDetails) ...[
              Row(
                children: [
                  for (var player = 0; player < 2; player++) ...[
                    if (player == 1) const SizedBox(width: 10),
                    Expanded(
                      child: PillButton(
                        label: game.name(player),
                        primary: _viewer == player,
                        onPressed: () => setState(() => _viewer = player),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Cada uno ve lo que respondió el otro y su propia predicción.',
                textAlign: TextAlign.center,
                style: TextStyle(color: PillaraTokens.muted),
              ),
              for (final result in game.results)
                _roundDetails(context, game, result),
            ],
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
  ) {
    // Solo el turno en el que la pareja respondió: su respuesta y mi predicción.
    final partner = 1 - _viewer;
    final turn = partner == 0 ? result.first : result.second;
    return Padding(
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
              const SizedBox(height: 12),
              GameResponsePair(
                prediction: (label: 'Tu predicción', value: turn.guess),
                answer: (
                  label: 'Respuesta de ${game.name(partner)}',
                  value: turn.answer,
                ),
                correct: turn.correct,
              ),
              const SizedBox(height: 6),
              if (turn.correct case final bool correct)
                Text(
                  correct ? 'Acierto · +1 punto' : 'No coincidió',
                  style: const TextStyle(color: PillaraTokens.pink),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultsArt extends StatelessWidget {
  const _ResultsArt({required this.winner});

  final int? winner;

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (winner == null) {
      return const Center(
        child: RomanticChromeArtView(
          RomanticChromeArt.successHearts,
          height: 96,
        ),
      );
    }
    if (reduced) return const SizedBox.shrink();
    return const Center(
      child: RomanticChromeArtView(RomanticChromeArt.confetti, height: 58),
    );
  }
}
