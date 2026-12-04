import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';

class GameScoreboard extends StatelessWidget {
  const GameScoreboard({
    required this.players,
    required this.competitive,
    required this.opportunities,
    required this.winner,
    super.key,
  });

  final List<({String name, int score})> players;
  final bool competitive;
  final int opportunities;
  final int? winner;

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    final winnerIndex = winner;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          winnerIndex == null
              ? Icons.favorite_border_rounded
              : Icons.emoji_events_outlined,
          size: 72,
          color: PillaraTokens.pink,
        ),
        const SizedBox(height: 18),
        Text(
          '¡Partida terminada!',
          textAlign: TextAlign.center,
          style: type.displaySmall?.copyWith(fontSize: 36),
        ),
        const SizedBox(height: 10),
        Text(
          switch (winnerIndex) {
            final int index => '${players[index].name} ganó la partida',
            _ when !competitive => 'Partida casual',
            _ when opportunities == 0 => 'Sin resultado competitivo',
            _ => 'Empate',
          },
          textAlign: TextAlign.center,
          style: type.titleMedium,
        ),
        if (competitive) ...[
          const SizedBox(height: 24),
          GlassCard(
            radius: 20,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, player) in players.indexed)
                    Expanded(
                      child: Column(
                        children: [
                          if (winnerIndex == index)
                            const Icon(
                              Icons.workspace_premium_outlined,
                              color: PillaraTokens.peach,
                            )
                          else if (winnerIndex != null)
                            const SizedBox(height: 24),
                          Text(player.name, textAlign: TextAlign.center),
                          const SizedBox(height: 7),
                          Text(
                            '${player.score} de $opportunities',
                            textAlign: TextAlign.center,
                            style: type.titleLarge,
                          ),
                          const Text('aciertos'),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
