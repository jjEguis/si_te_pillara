import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../data/local_game_history.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';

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
    return ListView(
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
            style: text.titleLarge,
          ),
        ),
        const SizedBox(height: 20),
        SegmentedButton<bool>(
          style: gameSegmentStyle,
          segments: const [
            ButtonSegment(value: false, label: Text('Resumen')),
            ButtonSegment(value: true, label: Text('Historial')),
          ],
          selected: {_showHistory},
          showSelectedIcon: false,
          onSelectionChanged: (values) =>
              setState(() => _showHistory = values.single),
        ),
        const SizedBox(height: 22),
        FutureBuilder<List<MatchSummary>>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () =>
                    setState(() => _history = widget.history.read()),
                child: const Text('No pudimos abrir el historial. Reintentar'),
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
                        radius: 16,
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
                            format.formatMediumDate(match.finishedAt.toLocal()),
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
              (total, match) => total + match.firstScore + match.secondScore,
            );
            return GlassCard(
              radius: 20,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${matches.length} ${matches.length == 1 ? 'partida' : 'partidas'}',
                      style: text.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      opportunities == 0
                          ? 'Las partidas competitivas con rondas jugadas mostrarán sus aciertos aquí.'
                          : '${(100 * hits / opportunities).round()} % de aciertos en competitivo',
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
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
