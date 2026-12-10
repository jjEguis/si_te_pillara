import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/romantic_chrome_art.dart';
import '../../online/presentation/profile_avatar.dart';

class GameScoreboard extends StatelessWidget {
  const GameScoreboard({
    required this.players,
    required this.competitive,
    required this.opportunities,
    required this.winner,
    this.playerAvatar,
    this.youIndex,
    this.animate = true,
    super.key,
  });

  final List<({String name, int score})> players;
  final bool competitive;
  final int opportunities;
  final int? winner;
  final Widget Function(int index)? playerAvatar;
  final int? youIndex;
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
    final hitRate = hasScores && players.isNotEmpty
        ? (100 *
                  players.fold(0, (sum, player) => sum + player.score) /
                  (opportunities * players.length))
              .round()
        : null;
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
          '¡Partida completada!',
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
                            index == youIndex ? 'Tú' : player.name,
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: type.titleMedium,
                          ),
                          if (hasScores) ...[
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${(player.score * tally).round()} / $opportunities',
                                semanticsLabel:
                                    '${player.score} de $opportunities aciertos',
                                textAlign: TextAlign.center,
                                style: type.displaySmall?.copyWith(
                                  fontSize: 26,
                                  letterSpacing: -.4,
                                  color: winnerIndex == index
                                      ? PillaraTokens.peach
                                      : PillaraTokens.ink,
                                ),
                              ),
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
        if (hitRate case final int value) ...[
          const SizedBox(height: 18),
          Text(
            'Aciertos en la partida',
            textAlign: TextAlign.center,
            style: type.bodyMedium?.copyWith(color: PillaraTokens.muted),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                PillaraIcons.heart,
                size: 14,
                color: accent.withValues(alpha: .45),
              ),
              const SizedBox(width: 8),
              Text('$value %', style: type.titleLarge?.copyWith(color: accent)),
              const SizedBox(width: 8),
              Icon(
                PillaraIcons.heart,
                size: 14,
                color: accent.withValues(alpha: .45),
              ),
            ],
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
        height: 124,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 176,
              height: 124,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      accent.withValues(alpha: (won ? .16 : .10) + .08 * flash),
                      accent.withValues(alpha: .03),
                      Colors.transparent,
                    ],
                    stops: const [0, .64, 1],
                  ),
                ),
              ),
            ),
            if (won) _LaurelWreath(progress: progress),
            Transform.scale(
              scale: .86 + .14 * entrance,
              child: won
                  ? const RomanticChromeArtView(
                      RomanticChromeArt.trophy,
                      height: 100,
                    )
                  : Icon(
                      PillaraIcons.heartStraight,
                      size: 74,
                      color: accent,
                      shadows: [
                        Shadow(
                          offset: const Offset(0, 2),
                          blurRadius: 14,
                          color: accent.withValues(alpha: .1),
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
                    PillaraIcons.heart,
                    size: size,
                    color: accent.withValues(alpha: .45 * flash),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _LaurelWreath extends StatelessWidget {
  const _LaurelWreath({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: const Size(176, 124),
    painter: _LaurelPainter(progress: progress),
  );
}

/// Laurel metálico dorado, a juego con el acabado Romantic Chrome.
class _LaurelPainter extends CustomPainter {
  _LaurelPainter({required this.progress});

  final double progress;

  static const _light = Color(0xffffe9b0);
  static const _gold = Color(0xffe3b75e);
  static const _deep = Color(0xff9c6a24);
  static const _shadow = Color(0xff4a2c0d);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .54);
    final rx = size.width * .46;
    final ry = size.height * .44;
    final reveal = Curves.easeOutCubic.transform(progress.clamp(0, 1));
    if (reveal <= 0) return;
    final stemShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [_light, _gold, _deep, _gold],
      stops: [0, .38, .7, 1],
    ).createShader(Offset.zero & size);
    for (final side in const [1.0, -1.0]) {
      Offset point(double t) {
        final angle = math.pi / 2 - side * t * 2.05;
        return center + Offset(math.cos(angle) * rx, math.sin(angle) * ry);
      }

      final path = Path()..moveTo(point(0).dx, point(0).dy);
      const steps = 24;
      for (var step = 1; step <= steps; step++) {
        final p = point(reveal * step / steps);
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..shader = stemShader,
      );

      const leaves = 9;
      for (var leaf = 0; leaf < leaves; leaf++) {
        final t = (leaf + .65) / (leaves + .3);
        if (t > reveal) continue;
        final fade = math.sin(math.pi * t).clamp(.25, 1.0);
        final angle = math.pi / 2 - side * t * 2.05;
        final position = point(t);
        canvas.save();
        canvas.translate(position.dx, position.dy);
        canvas.rotate(angle + side * .92);
        final width = (6 + 4 * fade) * .9;
        final height = (13 + 7 * fade) * .9;
        final shape = Path()
          ..moveTo(0, -height / 2)
          ..quadraticBezierTo(width, 0, 0, height / 2)
          ..quadraticBezierTo(-width, 0, 0, -height / 2)
          ..close();
        final bounds = Rect.fromCenter(
          center: Offset.zero,
          width: width * 2,
          height: height,
        );
        canvas.drawPath(
          shape.shift(const Offset(1.1, 1.4)),
          Paint()..color = _shadow.withValues(alpha: .5 * fade),
        );
        canvas.drawPath(
          shape,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _light.withValues(alpha: fade),
                _gold.withValues(alpha: fade),
                _deep.withValues(alpha: fade),
              ],
              stops: const [0, .45, 1],
            ).createShader(bounds),
        );
        canvas.drawPath(
          shape,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = .6
            ..color = _shadow.withValues(alpha: .6 * fade),
        );
        canvas.drawLine(
          Offset(-width * .25, -height * .18),
          Offset(-width * .1, height * .2),
          Paint()
            ..color = _light.withValues(alpha: .75 * fade)
            ..strokeWidth = .9
            ..strokeCap = StrokeCap.round,
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LaurelPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
