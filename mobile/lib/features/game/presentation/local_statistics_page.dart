import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/romantic_chrome_art.dart';
import '../../../shared/widgets/sliding_segments.dart';
import '../../online/data/online.dart';
import '../data/local_game_history.dart';
import '../domain/local_game.dart';

import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

class LocalStatisticsPage extends StatefulWidget {
  const LocalStatisticsPage({
    required this.history,
    required this.online,
    required this.onPlay,
    required this.onOnlineGame,
    required this.onBack,
    this.showHistory = false,
    super.key,
  });
  final LocalGameHistory history;
  final OnlineRepository online;
  final VoidCallback onPlay, onBack;
  final ValueChanged<String> onOnlineGame;
  final bool showHistory;

  @override
  State<LocalStatisticsPage> createState() => _LocalStatisticsPageState();
}

class _LocalStatisticsPageState extends State<LocalStatisticsPage> {
  late Future<List<MatchSummary>> _history = widget.history.read();
  late bool _showHistory = widget.showHistory;
  final _onlineGames = <String, OnlineGame>{};
  OnlineStatistics? _onlineStats;
  String? _next;
  bool _loadingOnline = false;
  bool _onlineError = false;

  @override
  void initState() {
    super.initState();
    _loadOnline();
  }

  @override
  void didUpdateWidget(LocalStatisticsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showHistory != widget.showHistory) {
      _showHistory = widget.showHistory;
    }
  }

  Future<void> _loadOnline() async {
    if (_loadingOnline) return;
    setState(() {
      _loadingOnline = true;
      _onlineError = false;
    });
    try {
      final page = await widget.online.list(history: true, cursor: _next);
      if (!mounted) return;
      setState(() {
        for (final game in page.games) {
          if (game.completedAt != null) {
            _onlineGames.putIfAbsent(game.id, () => game);
          }
        }
      });

      // Only the latest and recent cards need full scoreboards.
      final recent = _onlineGames.values.toList()
        ..sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
      await Future.wait([
        if (_onlineStats == null) _loadOnlineStats(),
        for (final game in recent.take(3))
          if (game.played == null) _loadOnlineDetail(game.id),
      ]);
      if (mounted) setState(() => _next = page.next);
    } on OnlineError catch (error) {
      if (!mounted) return;
      if (error.code == 'UNAUTHORIZED' || error.code == 'NO_ACTIVE_COUPLE') {
        setState(() {
          _onlineGames.clear();
          _onlineStats = null;
          _next = null;
        });
      } else {
        setState(() => _onlineError = true);
      }
    } catch (_) {
      if (mounted) setState(() => _onlineError = true);
    } finally {
      if (mounted) setState(() => _loadingOnline = false);
    }
  }

  Future<void> _loadOnlineStats() async {
    final statistics = await widget.online.statistics();
    if (mounted) setState(() => _onlineStats = statistics);
  }

  Future<void> _loadOnlineDetail(String id) async {
    try {
      final game = await widget.online.get(id);
      if (mounted && game.completedAt != null) {
        setState(() => _onlineGames[id] = game);
      }
    } on OnlineError catch (error) {
      if (error.code == 'UNAUTHORIZED' || error.code == 'NO_ACTIVE_COUPLE') {
        rethrow;
      }
      // The match still links to its result if the scoreboard cannot load.
    }
  }

  Widget _onlineStatus() {
    if (_loadingOnline) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Cargando partidas en línea',
          ),
        ),
      );
    }
    if (_onlineError || (_showHistory && _next != null)) {
      return TextButton(
        onPressed: _loadOnline,
        child: Text(
          _onlineError
              ? 'Reintentar carga de partidas en línea'
              : 'Ver más partidas',
        ),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        Align(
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
                const SizedBox(height: 8),
                const Center(
                  child: RomanticChromeArtView(
                    RomanticChromeArt.statistics,
                    height: 76,
                  ),
                ),
                const SizedBox(height: 16),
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
                    final local = snapshot.data!;
                    final matches = [
                      for (final match in local) _StatisticsMatch.local(match),
                      for (final entry in _onlineGames.values)
                        _StatisticsMatch.online(entry),
                    ]..sort((a, b) => b.finishedAt.compareTo(a.finishedAt));
                    if (matches.isEmpty) {
                      return Column(
                        children: [
                          if (!_loadingOnline) ...[
                            const Icon(
                              PillaraIcons.gameController,
                              size: 38,
                              color: PillaraTokens.pink,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Aquí aparecerán tus partidas terminadas.',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 20),
                            PillButton(
                              label: 'Jugar ahora',
                              primary: true,
                              onPressed: widget.onPlay,
                            ),
                          ],
                          _onlineStatus(),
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
                                  key: match.online == null
                                      ? ObjectKey(match.local)
                                      : ValueKey(match.online!.id),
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
                                    match.online?.title ?? match.modeTitle,
                                  ),
                                  subtitle: Text(
                                    '${match.type} · ${format.formatMediumDate(match.finishedAt.toLocal())}',
                                  ),
                                  children: [
                                    if (match.summary case final summary?)
                                      _HistoryDetails(match: summary),
                                    if (match.online case final game?)
                                      TextButton(
                                        onPressed: () =>
                                            widget.onOnlineGame(game.id),
                                        child: const Text('Ver resultado'),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          _onlineStatus(),
                        ],
                      );
                    }
                    final competitive = local.where(
                      (match) => match.mode == GameMode.competitive,
                    );
                    final opportunities = competitive.fold(
                      _onlineStats?.opportunities ?? 0,
                      (total, match) => total + match.rounds * 2,
                    );
                    final hits = competitive.fold(
                      _onlineStats?.correct ?? 0,
                      (total, match) =>
                          total + match.firstScore + match.secondScore,
                    );
                    final rate = opportunities == 0
                        ? null
                        : hits / opportunities;
                    final count =
                        local.length +
                        (_onlineStats?.matches ?? _onlineGames.length);
                    final format = MaterialLocalizations.of(context);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _LatestMatchPanel(match: matches.first),
                        const SizedBox(height: 12),
                        GlassCard(
                          radius: PillaraTokens.of(context).cardRadius,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(
                                  PillaraIcons.heart,
                                  color: PillaraTokens.pink,
                                  size: 26,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        rate == null
                                            ? 'Sin datos'
                                            : '${(rate * 100).round()}%',
                                        style: text.displaySmall?.copyWith(
                                          fontSize: 30,
                                          letterSpacing: -.8,
                                        ),
                                      ),
                                      Text(
                                        rate == null
                                            ? 'Aún no hay aciertos competitivos que medir.'
                                            : 'Aciertos en competitivo',
                                        style: text.bodyMedium?.copyWith(
                                          color: PillaraTokens.muted,
                                        ),
                                      ),
                                      if (_onlineStats case final online?
                                          when online.matches > 0)
                                        Text(
                                          'En línea · ${online.wins} victorias · ${online.losses} derrotas · ${online.ties} empates',
                                          style: text.bodySmall?.copyWith(
                                            color: PillaraTokens.muted,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (rate != null) _HitRate(value: rate),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            const Icon(
                              PillaraIcons.clock,
                              size: 19,
                              color: PillaraTokens.muted,
                            ),
                            const SizedBox(width: 8),
                            Text('Partidas recientes', style: text.titleMedium),
                            const Spacer(),
                            Text(
                              '$count ${count == 1 ? 'partida' : 'partidas'}',
                              style: text.bodyMedium?.copyWith(
                                color: PillaraTokens.muted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        for (final match in matches.take(3))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _RecentMatch(
                              match: match,
                              date: format.formatMediumDate(
                                match.finishedAt.toLocal(),
                              ),
                              onTap: () => setState(() => _showHistory = true),
                            ),
                          ),
                        _onlineStatus(),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 8,
          left: 8,
          child: IconButton(
            onPressed: widget.onBack,
            tooltip: 'Volver',
            icon: const Icon(PillaraIcons.arrowLeft),
          ),
        ),
      ],
    );
  }
}

class _StatisticsMatch {
  const _StatisticsMatch.local(MatchSummary match)
    : local = match,
      online = null;
  const _StatisticsMatch.online(OnlineGame game) : local = null, online = game;

  final MatchSummary? local;
  final OnlineGame? online;

  DateTime get finishedAt => local?.finishedAt ?? online!.completedAt!;
  String get type => online == null ? 'Local' : 'En línea';
  bool get casual => local?.mode == GameMode.casual || online?.mode == 'casual';
  String get modeTitle => casual ? 'Partida casual' : 'Partida competitiva';
  String get title => local?.categoryTitle ?? online?.title ?? modeTitle;

  MatchSummary? get summary {
    if (local != null) return local;
    final game = online!;
    if (game.played == null || game.players.length != 2) {
      return null;
    }
    return MatchSummary(
      finishedAt: finishedAt,
      mode: casual ? GameMode.casual : GameMode.competitive,
      firstScore: game.players.first.score,
      secondScore: game.players.last.score,
      rounds: game.played!,
      firstName: game.players.first.name,
      secondName: game.players.last.name,
      categoryTitle: game.title,
      questionKind: QuestionKind.values
          .where((kind) => kind.name == game.questionType)
          .firstOrNull,
    );
  }
}

class _LatestMatchPanel extends StatelessWidget {
  const _LatestMatchPanel({required this.match});

  final _StatisticsMatch match;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final format = MaterialLocalizations.of(context);
    final summary = match.summary;
    return GlassCard(
      radius: PillaraTokens.of(context).cardRadius,
      elevated: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                PillaraIcons.heart,
                size: 30,
                color: const Color(0xffffc4d5),
                shadows: const [
                  Shadow(color: Color(0xffe17ca9), blurRadius: 16),
                  Shadow(color: Color(0x99ff856e), blurRadius: 26),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Última partida',
              style: text.bodyMedium?.copyWith(color: PillaraTokens.muted),
            ),
            const SizedBox(height: 12),
            if (summary != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: _PlayerBadge(
                      name: summary.firstName,
                      fallback: 'Jugador 1',
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '${summary.firstScore} · ${summary.secondScore}',
                      style: text.displaySmall?.copyWith(fontSize: 30),
                    ),
                  ),
                  Expanded(
                    child: _PlayerBadge(
                      name: summary.secondName,
                      fallback: 'Jugador 2',
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 10),
            Text(
              '${match.title} · ${match.type}'
              ' · ${format.formatMediumDate(match.finishedAt.toLocal())}',
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(
                color: PillaraTokens.muted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerBadge extends StatelessWidget {
  const _PlayerBadge({required this.name, required this.fallback});

  final String? name;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final label = name ?? fallback;
    final initials = _initials(name);
    return Column(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xff6b3d55), Color(0xff3c2a4b)],
              ),
              border: Border.all(color: const Color(0x66ffc4d5)),
            ),
            child: initials.isEmpty
                ? const Icon(
                    PillaraIcons.user,
                    color: PillaraTokens.ink,
                    size: 22,
                  )
                : Text(
                    initials,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: PillaraTokens.ink,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}

String _initials(String? name) {
  final parts = (name ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty);
  return parts.take(2).map((part) => part[0]).join().toUpperCase();
}

class _RecentMatch extends StatelessWidget {
  const _RecentMatch({
    required this.match,
    required this.date,
    required this.onTap,
  });

  final _StatisticsMatch match;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final summary = match.summary;
    final radius = BorderRadius.circular(18);
    return GlassCard(
      radius: 18,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              const Icon(
                PillaraIcons.heart,
                size: 22,
                color: PillaraTokens.pink,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      match.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${match.type} · $date',
                      style: text.bodyMedium?.copyWith(
                        color: PillaraTokens.muted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (summary != null && !match.casual && summary.rounds > 0)
                Text(
                  '${summary.firstScore} · ${summary.secondScore}',
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              const SizedBox(width: 4),
              const Icon(
                PillaraIcons.caretRight,
                size: 20,
                color: PillaraTokens.muted,
              ),
            ],
          ),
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
                    '${(value * 100).round()}%',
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
