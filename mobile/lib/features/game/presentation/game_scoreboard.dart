import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../online/presentation/profile_avatar.dart';

class GameScoreboard extends StatelessWidget {
  const GameScoreboard({
    required this.players,
    required this.competitive,
    required this.opportunities,
    required this.winner,
    this.playerAvatar,
    this.animate = true,
    super.key,
  });

  final List<({String name, int score})> players;
  final bool competitive;
  final int opportunities;
  final int? winner;
  final Widget Function(int index)? playerAvatar;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = !animate || MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: reduceMotion ? 1 : 0, end: 1),
      duration: reduceMotion ? Duration.zero : PillaraTokens.celebrationMotion,
      builder: (context, progress, _) =>
          _result(context, reduceMotion ? 1 : progress),
    );
  }

  Widget _result(BuildContext context, double progress) {
    final type = Theme.of(context).textTheme;
    final hasScores = competitive && opportunities > 0;
    final winnerIndex = hasScores ? winner : null;
    final tally = const Interval(
      .20,
      1,
      curve: Curves.easeOutCubic,
    ).transform(progress);
    final accent = winnerIndex == null
        ? PillaraTokens.pink
        : PillaraTokens.peach;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ResultEmblem(
          won: winnerIndex != null,
          tied: hasScores && winnerIndex == null,
          progress: progress,
          accent: accent,
        ),
        const SizedBox(height: 10),
        Text(
          '¡Partida terminada!',
          textAlign: TextAlign.center,
          style: type.displaySmall?.copyWith(fontSize: 30, letterSpacing: -.65),
        ),
        const SizedBox(height: 8),
        Text(
          switch (winnerIndex) {
            final int index => '${players[index].name} ganó la partida',
            _ when !competitive => 'Partida casual',
            _ when !hasScores => 'Sin resultado competitivo',
            _ => 'Empate',
          },
          textAlign: TextAlign.center,
          style: type.titleMedium,
        ),
        const SizedBox(height: 20),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, player) in players.indexed) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(
                  child: GlassCard(
                    radius: 22,
                    elevated: winnerIndex == index,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 10,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          playerAvatar?.call(index) ??
                              ProfileAvatar(name: player.name, size: 56),
                          const SizedBox(height: 8),
                          Text(
                            player.name,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: type.titleMedium,
                          ),
                          if (hasScores) ...[
                            const SizedBox(height: 6),
                            Text(
                              '${(player.score * tally).round()} de $opportunities',
                              semanticsLabel:
                                  '${player.score} de $opportunities',
                              textAlign: TextAlign.center,
                              style: type.displaySmall?.copyWith(
                                fontSize: 26,
                                letterSpacing: -.4,
                                color: winnerIndex == index
                                    ? PillaraTokens.peach
                                    : PillaraTokens.ink,
                              ),
                            ),
                            const Text(
                              'aciertos',
                              style: TextStyle(color: PillaraTokens.muted),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (hasScores && players.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Aciertos en la partida',
            textAlign: TextAlign.center,
            style: type.bodyMedium?.copyWith(color: PillaraTokens.muted),
          ),
          const SizedBox(height: 3),
          Text(
            '${(100 * players.fold(0, (sum, player) => sum + player.score) / (opportunities * players.length)).round()} %',
            textAlign: TextAlign.center,
            style: type.titleLarge?.copyWith(color: accent),
          ),
        ],
      ],
    );
  }
}

class _ResultEmblem extends StatelessWidget {
  const _ResultEmblem({
    required this.won,
    required this.tied,
    required this.progress,
    required this.accent,
  });

  final bool won;
  final bool tied;
  final double progress;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final flash = 4 * progress * (1 - progress);
    final entrance = Curves.easeOutCubic.transform(progress);
    return ExcludeSemantics(
      child: SizedBox(
        height: 112,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 164,
              height: 112,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: (won ? .24 : .13) + .16 * flash),
                      accent.withValues(alpha: .045),
                      Colors.transparent,
                    ],
                    stops: const [0, .64, 1],
                  ),
                ),
              ),
            ),
            Transform.scale(
              scale: .86 + .14 * entrance,
              child: Icon(
                won
                    ? Icons.emoji_events_outlined
                    : Icons.favorite_border_rounded,
                size: 78,
                color: accent,
                shadows: [
                  Shadow(
                    offset: const Offset(0, 2),
                    blurRadius: 22,
                    color: accent.withValues(alpha: won ? .42 : .22),
                  ),
                ],
              ),
            ),
            if (tied && flash > 0)
              for (final (x, y, size) in const [
                (-69.0, -24.0, 18.0),
                (-47.0, -43.0, 13.0),
                (49.0, -39.0, 16.0),
                (70.0, -19.0, 12.0),
              ])
                Transform.translate(
                  offset: Offset(x * (.48 + .52 * entrance), y * entrance),
                  child: Icon(
                    Icons.favorite_rounded,
                    size: size,
                    color: accent.withValues(alpha: .62 * flash),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
