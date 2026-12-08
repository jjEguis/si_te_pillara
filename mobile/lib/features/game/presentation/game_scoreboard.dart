import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';

class GameScoreboard extends StatelessWidget {
  const GameScoreboard({
    required this.players,
    required this.competitive,
    required this.opportunities,
    required this.winner,
    this.animate = true,
    super.key,
  });

  final List<({String name, int score})> players;
  final bool competitive;
  final int opportunities;
  final int? winner;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = !animate || MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      duration: reduceMotion ? Duration.zero : PillaraTokens.celebrationMotion,
      builder: (context, progress, emblem) =>
          _result(context, reduceMotion ? 1 : progress, emblem!),
      child: Icon(
        winner == null
            ? Icons.favorite_border_rounded
            : Icons.emoji_events_outlined,
        size: 72,
        color: PillaraTokens.pink,
      ),
    );
  }

  Widget _result(BuildContext context, double progress, Widget emblem) {
    final type = Theme.of(context).textTheme;
    final winnerIndex = winner;
    final tied = competitive && opportunities > 0 && winnerIndex == null;
    final entrance = const Interval(
      0,
      .68,
      curve: Curves.easeOutBack,
    ).transform(progress);
    final card = const Interval(
      .18,
      .78,
      curve: Curves.easeOutCubic,
    ).transform(progress);
    final tally = const Interval(
      .27,
      1,
      curve: Curves.easeOutCubic,
    ).transform(progress);
    final light = 4 * progress * (1 - progress);
    final drift = Curves.easeOutCubic.transform(progress);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            if (light > 0)
              IgnorePointer(
                child: SizedBox(
                  width: 144,
                  height: 72,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        colors: [
                          (winnerIndex == null
                                  ? PillaraTokens.pink
                                  : PillaraTokens.peach)
                              .withValues(alpha: .45 * light),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Transform.scale(
              scale: .76 + .24 * entrance,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: PillaraTokens.glassElevated,
                  border: Border.all(color: PillaraTokens.glassEdge),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: emblem,
                ),
              ),
            ),
            if (tied && light > 0)
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      for (final (x, y, size) in const [
                        (-69.0, -24.0, 18.0),
                        (-47.0, -43.0, 13.0),
                        (49.0, -39.0, 16.0),
                        (70.0, -19.0, 12.0),
                      ])
                        Transform.translate(
                          offset: Offset(x * (.48 + .52 * drift), y * drift),
                          child: Icon(
                            Icons.favorite_rounded,
                            size: size,
                            color: PillaraTokens.pink.withValues(alpha: light),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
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
          Transform.translate(
            offset: Offset(0, 12 * (1 - card)),
            child: GlassCard(
              radius: 22,
              elevated: true,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 20,
                  horizontal: 10,
                ),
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
                              '${(player.score * tally).round()} de $opportunities',
                              semanticsLabel:
                                  '${player.score} de $opportunities',
                              textAlign: TextAlign.center,
                              style: type.displaySmall?.copyWith(
                                fontSize: 31,
                                letterSpacing: -.4,
                              ),
                            ),
                            const Text('aciertos'),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
