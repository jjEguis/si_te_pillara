import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/sliding_segments.dart';
import '../data/local_game_history.dart';
import '../domain/local_game.dart';

class LocalStatisticsPage extends StatefulWidget {
  const LocalStatisticsPage({
    required this.history,
    required this.onPlay,
    super.key,
  });
  final LocalGameHistory history;
  final VoidCallback onPlay;

  @override
  State<LocalStatisticsPage> createState() => _LocalStatisticsPageState();
}

class _LocalStatisticsPageState extends State<LocalStatisticsPage> {
  late Future<List<MatchSummary>> _history = widget.history.read();
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            PillaraTokens.of(context).pageInset,
            60,
            PillaraTokens.of(context).pageInset,
            16,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(
                'Estadísticas',
                textAlign: TextAlign.center,
                style: text.displaySmall?.copyWith(fontSize: 35),
              ),
            ),
            const SizedBox(height: 20),
            SlidingSegments<bool>(
              options: const [
                (value: false, label: 'Resumen'),
                (value: true, label: 'Historial'),
              ],
              selected: _showHistory,
              onSelect: (showHistory) =>
                  setState(() => _showHistory = showHistory),
            ),
            const SizedBox(height: 22),
            FutureBuilder<List<MatchSummary>>(
              future: _history,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return TextButton(
                    onPressed: () {
                      final history = widget.history.read();
                      setState(() {
                        _history = history;
                      });
                    },
                    child: const Text(
                      'No pudimos abrir el historial. Reintentar',
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando historial',
                    ),
                  );
                }
                final matches = snapshot.data!;
                if (matches.isEmpty) {
                  return Column(
                    children: [
                      const Icon(
                        Icons.sports_esports_outlined,
                        size: 38,
                        color: PillaraTokens.pink,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Aquí aparecerán las partidas que terminen en este dispositivo.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      PillButton(
                        label: 'Jugar ahora',
                        primary: true,
                        onPressed: widget.onPlay,
                      ),
                    ],
                  );
                }
                if (_showHistory) {
                  final format = MaterialLocalizations.of(context);
                  return Column(
                    children: [
                      for (final match in matches)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: GlassCard(
                            radius: PillaraTokens.of(context).cardRadius,
                            gradient: PillaraTokens.optionGlass,
                            child: ExpansionTile(
                              shape: const Border(),
                              collapsedShape: const Border(),
                              expandedCrossAxisAlignment:
                                  CrossAxisAlignment.stretch,
                              childrenPadding: const EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                12,
                              ),
                              title: Text(
                                match.mode == GameMode.casual
                                    ? 'Partida casual'
                                    : 'Partida competitiva',
                              ),
                              subtitle: Text(
                                format.formatMediumDate(
                                  match.finishedAt.toLocal(),
                                ),
                              ),
                              children: [_HistoryDetails(match: match)],
                            ),
                          ),
                        ),
                    ],
                  );
                }
                final competitive = matches.where(
                  (match) => match.mode == GameMode.competitive,
                );
                final opportunities = competitive.fold(
                  0,
                  (total, match) => total + match.rounds * 2,
                );
                final hits = competitive.fold(
                  0,
                  (total, match) =>
                      total + match.firstScore + match.secondScore,
                );
                return GlassCard(
                  radius: PillaraTokens.of(context).cardRadius,
                  elevated: true,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${matches.length} ${matches.length == 1 ? 'partida' : 'partidas'}',
                          style: text.titleLarge,
                        ),
                        const SizedBox(height: 16),
                        if (opportunities == 0)
                          const Text(
                            'Las partidas competitivas con rondas jugadas mostrarán sus aciertos aquí.',
                          )
                        else ...[
                          _HitRate(value: hits / opportunities),
                          const SizedBox(height: 14),
                          Text(
                            '${(100 * hits / opportunities).round()} % de aciertos en competitivo',
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _HitRate extends StatelessWidget {
  const _HitRate({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: 70,
        child: Stack(
          fit: StackFit.expand,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: reduceMotion ? value : 0, end: value),
              duration: reduceMotion
                  ? Duration.zero
                  : PillaraTokens.revealMotion,
              curve: Curves.easeOutCubic,
              builder: (context, progress, _) => CircularProgressIndicator(
                value: reduceMotion ? value : progress,
                color: PillaraTokens.pink,
                backgroundColor: PillaraTokens.elevated,
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.all(9),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${(value * 100).round()} %',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryDetails extends StatelessWidget {
  const _HistoryDetails({required this.match});

  final MatchSummary match;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final labelStyle = text.bodyMedium?.copyWith(fontWeight: FontWeight.w700);
    final valueStyle = text.bodyMedium?.copyWith(
      color: PillaraTokens.muted,
      fontWeight: FontWeight.w400,
    );
    final hasScore = match.mode == GameMode.competitive && match.rounds > 0;
    final players = [
      (name: match.firstName ?? 'Jugador 1', score: match.firstScore),
      (name: match.secondName ?? 'Jugador 2', score: match.secondScore),
    ];
    final details = [
      if (match.categoryTitle case final category?) ('Categoría', category),
      if (match.questionKind case final kind?)
        ('Tipo de preguntas', kind.label),
      ('Rondas jugadas', '${match.rounds}'),
      ('Rondas omitidas', '${match.skipped}'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 24, color: PillaraTokens.border),
        Semantics(
          header: true,
          child: Text('Jugadores', style: text.titleMedium),
        ),
        if (match.firstName == null && match.secondName == null)
          Text('Esta partida no tiene nombres guardados.', style: valueStyle),
        for (final player in players)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: Text(player.name, style: text.bodyMedium)),
                if (hasScore) ...[
                  const SizedBox(width: 16),
                  Text(
                    '${player.score}',
                    semanticsLabel: 'Puntaje ${player.score}',
                    style: valueStyle,
                  ),
                ],
              ],
            ),
          ),
        const Divider(height: 28, color: PillaraTokens.border),
        Semantics(
          header: true,
          child: Text('Partida', style: text.titleMedium),
        ),
        for (final (label, value) in details)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text.rich(
              TextSpan(
                style: valueStyle,
                children: [
                  TextSpan(text: '$label\n', style: labelStyle),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
