import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';
import 'package:si_te_pillara/shared/widgets/romantic_chrome_art.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../game/domain/local_game.dart';
import '../../game/presentation/game_frame.dart';
import '../../game/presentation/game_preparation.dart';
import '../../game/presentation/game_question.dart';
import '../../game/presentation/game_reveal.dart';
import '../../game/presentation/game_scoreboard.dart';
import '../data/online.dart';
import '../data/online_feed.dart';
import 'online_pair_page.dart';
import 'profile_avatar.dart';

class OnlineGamePage extends StatefulWidget {
  const OnlineGamePage({
    required this.repository,
    required this.id,
    required this.onBack,
    required this.onRematch,
    required this.onStatistics,
    required this.onRoulette,
    super.key,
  });
  final OnlineRepository repository;
  final String id;
  final VoidCallback onBack, onStatistics;
  final ValueChanged<String> onRematch, onRoulette;

  @override
  State<OnlineGamePage> createState() => _OnlineGamePageState();
}

class _OnlineGamePageState extends State<OnlineGamePage> {
  final _text = TextEditingController();
  final _keys = <String, String>{};
  final _seenReveals = <(String, bool?)>{};
  final _predictIntroSeen = <String>{};
  (String, bool?)? _visibleReveal;
  bool _animateReveal = false;
  bool _resultSeen = false;
  bool _animateResult = false;
  bool _detailsAvailable = false;
  bool _showDetails = false;
  Timer? _detailsExpiry;
  OnlineGame? _game;
  OnlineFeed? _feed;
  String? _viewer, _error, _choice;
  bool _busy = false,
      _fetching = false,
      _again = false,
      _loading = true,
      _connected = false;
  late final _life = AppLifecycleListener(onResume: () => unawaited(_reload()));

  @override
  void initState() {
    super.initState();
    _life;
    unawaited(_reload());
  }

  Future<void> _reload() async {
    if (_fetching) {
      _again = true;
      return;
    }
    _fetching = true;
    try {
      final viewer = _viewer ?? (await widget.repository.profile()).id;
      final game = await widget.repository.get(widget.id);
      if (!mounted) return;
      _viewer = viewer;
      _apply(game, clearError: !_busy);
      if (game.status == 'ACTIVE' || game.status == 'WAITING') {
        _feed ??= OnlineFeed(
          widget.repository,
          () => unawaited(_reload()),
          gameId: widget.id,
          onConnection: (connected) {
            if (mounted) setState(() => _connected = connected);
          },
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is OnlineError ? e.message : 'No pudimos cargar la partida.';
        if (e is OnlineError &&
            {'GAME_NOT_FOUND', 'UNAUTHORIZED'}.contains(e.code)) {
          _game = null;
          _visibleReveal = null;
          _animateReveal = false;
          _animateResult = false;
          _detailsExpiry?.cancel();
          _detailsAvailable = false;
          _showDetails = false;
          _feed?.dispose();
          _feed = null;
          _text.clear();
          _keys.clear();
        }
      });
    } finally {
      _fetching = false;
      if (mounted) setState(() => _loading = false);
      if (mounted && _again) {
        _again = false;
        unawaited(_reload());
      }
    }
  }

  void _apply(OnlineGame game, {required bool clearError}) {
    if (game.version < (_game?.version ?? 0)) return;
    final detailTime = game.completedAt
        ?.add(const Duration(hours: 24))
        .difference(DateTime.now());
    _detailsExpiry?.cancel();
    setState(() {
      _detailsAvailable =
          game.details.isNotEmpty &&
          (detailTime == null || detailTime > Duration.zero);
      if (!_detailsAvailable) _showDetails = false;
      if (_game?.phase != game.phase ||
          _game?.turn?.id != game.turn?.id ||
          game.turn?.ownAnswered == true) {
        _text.clear();
        _choice = null;
      }
      if (_game?.phase != game.phase || _game?.turn?.id != game.turn?.id) {
        _keys.clear();
      }
      final turn = game.turn;
      final revealKey = turn == null || turn.reveal == null
          ? null
          : (turn.id, turn.reveal!.accepted);
      if (revealKey != _visibleReveal) {
        _visibleReveal = revealKey;
        _animateReveal =
            revealKey != null && _seenReveals.add(revealKey) && _game != null;
      }
      if (game.status == 'COMPLETED' && !_resultSeen) {
        _animateResult = _game?.status == 'ACTIVE';
        _resultSeen = true;
      }
      _game = game;
      if (clearError) _error = null;
    });
    if (_detailsAvailable && detailTime != null) {
      _detailsExpiry = Timer(detailTime, () {
        setState(() {
          _detailsAvailable = false;
          _showDetails = false;
        });
      });
    }
    if (game.status == 'COMPLETED' || game.status == 'CANCELLED') {
      _feed?.dispose();
      _feed = null;
    }
  }

  Future<void> _command(
    String action, {
    String? turn,
    Map<String, Object?>? data,
  }) async {
    if (_busy) return;
    final signature = '$action/$turn/$data';
    final key = _keys.putIfAbsent(signature, commandKey);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final game = await widget.repository.play(
        widget.id,
        action,
        key,
        turn: turn,
        data: data,
      );
      if (mounted) {
        _keys.remove(signature);
        _apply(game, clearError: true);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is OnlineError
              ? e.message
              : 'No pudimos enviar tu acción.',
        );
        if (e is OnlineError &&
            {
              'TURN_CLOSED',
              'GAME_NOT_FOUND',
              'UNAUTHORIZED',
              'ANSWER_ALREADY_CONFIRMED',
            }.contains(e.code)) {
          unawaited(_reload());
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rematch(OnlineGame game) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final next = await widget.repository.rematch(
        game,
        _keys.putIfAbsent('rematch', commandKey),
      );
      if (mounted) widget.onRematch(next.id);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is OnlineError
              ? e.message
              : 'No pudimos iniciar la revancha.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _life.dispose();
    _detailsExpiry?.cancel();
    _feed?.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    final turn = game?.turn;
    final round = turn == null ? null : turn.ordinal ~/ 2 + 1;
    final waiting = game?.status == 'WAITING';
    final phase = game?.phase;
    final phaseTitle = switch (phase) {
      'ANSWER' => 'Responde',
      'PREDICT' => 'Adivina',
      'REVIEW' => 'Revisa',
      _ => 'Partida en línea',
    };
    final finished = game?.status == 'COMPLETED' || game?.status == 'CANCELLED';
    final predictIntro =
        game != null &&
        phase == 'PREDICT' &&
        game.ownProgress == 0 &&
        !_predictIntroSeen.contains(game.id);
    final frame = GameFrame(
      title: finished
          ? 'Resultados'
          : waiting
          ? 'Partida en línea'
          : phase != null
          ? (turn == null
                ? phaseTitle
                : '$phaseTitle ${game!.ownProgress + 1} de ${game.phaseTotal}')
          : round == null
          ? 'Partida en línea'
          : 'Ronda $round de ${game!.count}',
      onBack: widget.onBack,
      subtitle: finished ? game?.title : null,
      adaptiveHeader: finished,
      progress: finished || waiting
          ? null
          : phase != null && game!.phaseTotal > 0
          ? (game.ownProgress / game.phaseTotal).clamp(0.0, 1.0)
          : round == null
          ? null
          : round / game!.count,
      steps: phase == null ? game?.count : game?.phaseTotal,
      progressGroup: phase,
      footer: game == null || predictIntro ? null : _actions(game),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_loading)
            const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Cargando partida',
              ),
            ),
          if (_error case final String error) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            TextButton(
              onPressed: _busy ? null : _reload,
              child: const Text('Actualizar partida'),
            ),
          ],
          if (game != null) ...[
            if (!finished && !_connected)
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text(
                  'Conectando avisos…',
                  style: TextStyle(color: PillaraTokens.muted),
                ),
              ),
            if (finished)
              _results(game)
            else if (waiting)
              GameWaitPanel(
                title: game.title,
                description: game.createdBy == _viewer
                    ? 'Esperando a que tu pareja acepte la invitación.'
                    : 'Tu pareja te invitó a jugar.',
              )
            else if (predictIntro)
              _predictIntro(game)
            else if (turn != null)
              turn.reveal == null && !turn.ownAnswered
                  ? QuestionEntrance(
                      identity: (phase, turn.id),
                      child: _round(game, turn),
                    )
                  : _round(game, turn)
            else if (game.phased)
              _phaseWait(game),
          ],
        ],
      ),
    );
    if (turn != null && turn.options.isNotEmpty) {
      return GamePreparation(onBack: widget.onBack, child: frame);
    }
    return frame;
  }

  Widget _actions(OnlineGame game) {
    if (game.status == 'CANCELLED') {
      return PillButton(
        label: 'Volver a Pareja',
        primary: true,
        onPressed: widget.onBack,
      );
    }
    if (game.status == 'COMPLETED') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PillButton(
            label: 'Jugar de nuevo',
            icon: PillaraIcons.arrowRight,
            primary: true,
            onPressed: _busy ? null : () => _rematch(game),
          ),
          const SizedBox(height: 10),
          PillButton(
            label: 'Ver estadísticas',
            icon: PillaraIcons.chartBar,
            onPressed: _busy ? null : widget.onStatistics,
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => widget.onRoulette(game.questionType),
            child: const Text('Revancha con ruleta'),
          ),
        ],
      );
    }
    final turn = game.turn;
    final reveal = turn?.reveal;
    final openInput = turn != null && reveal == null && !turn.ownAnswered;
    final judge =
        reveal != null &&
        game.competitive &&
        reveal.accepted == null &&
        turn!.subject;
    final ack =
        !game.phased &&
        reveal != null &&
        (!game.competitive || reveal.accepted != null) &&
        !turn!.acknowledged;
    final answer = turn?.open == true ? _text.text.trim() : _choice;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (game.status == 'WAITING' && game.createdBy != _viewer)
          PillButton(
            label: 'Aceptar partida',
            primary: true,
            onPressed: _busy ? null : () => _command('join'),
          ),
        if (openInput) ...[
          PillButton(
            label: turn.subject ? 'Enviar respuesta' : 'Confirmar predicción',
            primary: true,
            onPressed: _busy || answer == null || answer.isEmpty
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    unawaited(
                      _command(
                        'answers',
                        turn: turn.id,
                        data: {turn.open ? 'answerText' : 'optionId': answer},
                      ),
                    );
                  },
          ),
        ],
        if (judge) ...[
          PillButton(
            label: 'Sí, cuenta como acierto',
            primary: true,
            onPressed: _busy
                ? null
                : () => _command(
                    'validate',
                    turn: turn.id,
                    data: {'accepted': true},
                  ),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => _command(
                    'validate',
                    turn: turn.id,
                    data: {'accepted': false},
                  ),
            child: const Text('No coincidió'),
          ),
        ],
        if (ack)
          PillButton(
            label: 'Continuar',
            primary: true,
            onPressed: _busy ? null : () => _command('ack', turn: turn.id),
          ),
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  if (await confirmOnline(
                        context,
                        '¿Abandonar la partida?',
                        'La partida se cerrará para ambos jugadores.',
                        'Abandonar',
                      ) &&
                      mounted) {
                    await _command('cancel');
                  }
                },
          child: const Text('Abandonar partida'),
        ),
      ],
    );
  }

  Widget _phaseWait(OnlineGame game) => GameWaitPanel(
    title: game.nextStep(_viewer),
    description:
        'Tu pareja lleva ${game.partnerProgress} de ${game.phaseTotal}.',
    hint: 'Puedes volver a Pareja y retomar esta partida más tarde.',
  );

  Widget _round(OnlineGame game, OnlineTurn turn) {
    final reveal = turn.reveal;
    if (reveal != null) {
      final subject = game.players
          .where((player) => (player.id == _viewer) == turn.subject)
          .firstOrNull;
      final predictor = game.players
          .where((player) => (player.id == _viewer) != turn.subject)
          .firstOrNull;
      return GameReveal(
        key: ValueKey(turn.id),
        prompt: turn.prompt,
        prediction: (
          label: turn.subject
              ? (predictor == null
                    ? 'Predicción de tu pareja'
                    : 'Predicción de ${predictor.name}')
              : 'Tu predicción',
          value: reveal.prediction,
        ),
        answer: turn.subject
            ? null
            : (
                label: subject == null
                    ? 'Respuesta de tu pareja'
                    : 'Respuesta de ${subject.name}',
                value: reveal.answer,
              ),
        correct: reveal.accepted,
        points: game.competitive && reveal.accepted == true ? '+1 punto' : null,
        message: turn.acknowledged
            ? 'Esperando a que tu pareja confirme el avance.'
            : game.competitive && reveal.accepted == null
            ? (turn.subject
                  ? 'Confirma si la predicción cuenta como acierto.'
                  : 'Tu pareja decidirá si tu predicción cuenta como acierto.')
            : null,
        animate: _animateReveal,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (game.competitive && !game.phased)
          Text(
            game.players.map((p) => '${p.name} ${p.score}').join('   ·   '),
            textAlign: TextAlign.center,
            style: const TextStyle(color: PillaraTokens.muted),
          ),
        const SizedBox(height: 22),
        QuestionPrompt(turn.prompt),
        const SizedBox(height: 14),
        if (turn.ownAnswered)
          const Text(
            'Respuesta confirmada. Esperando a tu pareja.',
            textAlign: TextAlign.center,
          )
        else ...[
          Text(
            turn.subject
                ? 'Responde por ti.'
                : (game.phased
                      ? '¿Qué respondió tu pareja?'
                      : '¿Qué crees que responderá tu pareja?'),
            textAlign: TextAlign.center,
          ),
          if (!game.phased && turn.partnerAnswered)
            const Text(
              'Tu pareja ya respondió.',
              textAlign: TextAlign.center,
              style: TextStyle(color: PillaraTokens.muted),
            ),
          const SizedBox(height: 20),
          if (turn.open)
            TextField(
              controller: _text,
              autofillHints: null,
              maxLength: answerLimit,
              minLines: 4,
              maxLines: 7,
              readOnly: _busy,
              autocorrect: false,
              enableSuggestions: false,
              decoration: gameField(
                turn.subject ? 'Tu respuesta' : 'Tu predicción',
              ),
              onChanged: (_) => setState(() {}),
            )
          else
            QuestionOptions(
              options: turn.options,
              selected: _choice,
              onSelect: _busy
                  ? null
                  : (choice) => setState(() => _choice = choice),
            ),
        ],
      ],
    );
  }

  Widget _predictIntro(OnlineGame game) {
    final partner =
        game.players
            .where((player) => player.id != _viewer)
            .firstOrNull
            ?.name ??
        'tu pareja';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(
          child: RomanticChromeArtView(
            RomanticChromeArt.successHearts,
            height: 150,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Ahora adivina qué respondió $partner',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(fontSize: 31),
        ),
        const SizedBox(height: 12),
        const Text(
          'Hora de descubrir qué tan conectados están.',
          textAlign: TextAlign.center,
          style: TextStyle(color: PillaraTokens.muted),
        ),
        const SizedBox(height: 22),
        PillButton(
          label: 'Vamos a adivinar',
          icon: PillaraIcons.arrowRight,
          primary: true,
          onPressed: () => setState(() => _predictIntroSeen.add(game.id)),
        ),
      ],
    );
  }

  Widget _results(OnlineGame game) {
    if (game.status == 'CANCELLED') {
      return Text(
        'Partida abandonada',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.displaySmall,
      );
    }
    final players = game.players;
    final kind = QuestionKind.values
        .where((kind) => kind.name == game.questionType)
        .firstOrNull;
    final played = game.played ?? game.count;
    final winner = !game.competitive || played == 0 || game.tied
        ? -1
        : game.winnerId != null
        ? players.indexWhere((player) => player.id == game.winnerId)
        : players.length != 2 || players[0].score == players[1].score
        ? -1
        : (players[0].score > players[1].score ? 0 : 1);
    final you = players.indexWhere((player) => player.id == _viewer);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (winner < 0)
          const Center(
            child: RomanticChromeArtView(
              RomanticChromeArt.successHearts,
              height: 92,
            ),
          )
        else if (!MediaQuery.disableAnimationsOf(context))
          const Center(
            child: RomanticChromeArtView(
              RomanticChromeArt.confetti,
              height: 54,
            ),
          ),
        const SizedBox(height: 10),
        GameScoreboard(
          players: [
            for (final player in players)
              (name: player.name, score: player.score),
          ],
          competitive: game.competitive,
          opportunities: played,
          winner: winner < 0 ? null : winner,
          youIndex: you < 0 ? null : you,
          playerAvatar: (index) {
            final player = players[index];
            return ProfileAvatar(
              key: ValueKey(player.id),
              repository: widget.repository,
              userId: player.id,
              name: player.name,
              hasAvatar: player.hasAvatar,
              size: 56,
            );
          },
          animate: _animateResult,
        ),
        const SizedBox(height: 14),
        if (kind != null)
          Text(
            'Tipo de preguntas · ${kind.label}',
            textAlign: TextAlign.center,
          ),
        if (!game.phased)
          Text(
            '$played jugadas',
            textAlign: TextAlign.center,
            style: const TextStyle(color: PillaraTokens.muted),
          ),
        if (_detailsAvailable) ...[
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
          const Text(
            'Disponible durante 24 horas',
            textAlign: TextAlign.center,
            style: TextStyle(color: PillaraTokens.muted),
          ),
          if (_showDetails)
            for (final detail in game.details)
              if (detail.predictorId == _viewer)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        detail.prompt,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      GameResponsePair(
                        prediction: (
                          label: 'Tu predicción',
                          value: detail.prediction,
                        ),
                        answer: (
                          label:
                              'Respuesta de ${_name(game, detail.subjectId)}',
                          value: detail.answer,
                        ),
                        correct: detail.accepted,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        detail.accepted ? 'Acierto · +1 punto' : 'No coincidió',
                        style: const TextStyle(color: PillaraTokens.muted),
                      ),
                    ],
                  ),
                ),
        ],
      ],
    );
  }

  String _name(OnlineGame game, String id) =>
      game.players.where((player) => player.id == id).firstOrNull?.name ??
      'Jugador';
}
