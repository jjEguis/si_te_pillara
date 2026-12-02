import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../game/domain/local_game.dart';
import '../../game/presentation/game_frame.dart';
import '../data/online.dart';
import '../data/online_feed.dart';
import 'online_pair_page.dart';

class OnlineGamePage extends StatefulWidget {
  const OnlineGamePage({
    required this.repository,
    required this.id,
    required this.onBack,
    required this.onRematch,
    required this.onRoulette,
    super.key,
  });
  final OnlineRepository repository;
  final String id;
  final VoidCallback onBack;
  final ValueChanged<String> onRematch, onRoulette;

  @override
  State<OnlineGamePage> createState() => _OnlineGamePageState();
}

class _OnlineGamePageState extends State<OnlineGamePage> {
  final _text = TextEditingController();
  final _keys = <String, String>{};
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
    setState(() {
      if (_game?.phase != game.phase ||
          _game?.turn?.id != game.turn?.id ||
          game.turn?.ownAnswered == true) {
        _text.clear();
        _choice = null;
      }
      if (_game?.phase != game.phase || _game?.turn?.id != game.turn?.id) {
        _keys.clear();
      }
      _game = game;
      if (clearError) _error = null;
    });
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
    return GameFrame(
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
      progress: finished || waiting
          ? null
          : phase != null && game!.phaseTotal > 0
          ? (game.ownProgress / game.phaseTotal).clamp(0.0, 1.0)
          : round == null
          ? null
          : round / game!.count,
      footer: game == null ? null : _actions(game),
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
            else if (waiting) ...[
              const Icon(
                Icons.hourglass_empty_rounded,
                size: 45,
                color: PillaraTokens.pink,
              ),
              const SizedBox(height: 20),
              Text(
                game.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              Text(
                game.createdBy == _viewer
                    ? 'Esperando a que tu pareja acepte la invitación.'
                    : 'Tu pareja te invitó a jugar.',
                textAlign: TextAlign.center,
              ),
            ] else if (turn != null)
              _round(game, turn)
            else if (game.phased)
              _phaseWait(game),
          ],
        ],
      ),
    );
  }

  Widget _actions(OnlineGame game) {
    if (game.status == 'CANCELLED' || game.status == 'COMPLETED') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (game.status == 'COMPLETED') ...[
            PillButton(
              label: 'Revancha',
              icon: Icons.arrow_forward_rounded,
              primary: true,
              onPressed: _busy ? null : () => _rematch(game),
            ),
            const SizedBox(height: 10),
            PillButton(
              label: 'Revancha con ruleta',
              onPressed: _busy
                  ? null
                  : () => widget.onRoulette(game.questionType),
            ),
            const SizedBox(height: 10),
          ],
          PillButton(
            label: 'Volver a Pareja',
            primary: game.status == 'CANCELLED',
            onPressed: widget.onBack,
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
          if (!game.phased || game.phase == 'ANSWER')
            TextButton(
              onPressed: _busy ? null : () => _command('skip', turn: turn.id),
              child: const Text('Omitir pregunta'),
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

  Widget _phaseWait(OnlineGame game) => Semantics(
    liveRegion: true,
    child: Column(
      children: [
        const Icon(
          Icons.hourglass_empty_rounded,
          size: 40,
          color: PillaraTokens.pink,
        ),
        const SizedBox(height: 18),
        Text(
          game.nextStep(_viewer),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        Text(
          'Tu pareja lleva ${game.partnerProgress} de ${game.phaseTotal}.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        const Text(
          'Puedes volver a Pareja y retomar esta partida más tarde.',
          textAlign: TextAlign.center,
          style: TextStyle(color: PillaraTokens.muted),
        ),
      ],
    ),
  );

  Widget _round(OnlineGame game, OnlineTurn turn) {
    final type = Theme.of(context).textTheme;
    final reveal = turn.reveal;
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
        Text(turn.prompt, textAlign: TextAlign.center, style: type.titleLarge),
        const SizedBox(height: 14),
        if (reveal != null) ...[
          Text(
            switch (reveal.accepted) {
              true => '¡Coincidieron! +1 punto',
              false => 'Esta vez no coincidieron',
              null => '¿Coincidieron?',
            },
            textAlign: TextAlign.center,
            style: type.titleMedium,
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _response('Respuesta', reveal.answer)),
              const SizedBox(width: 10),
              Expanded(child: _response('Predicción', reveal.prediction)),
            ],
          ),
          const SizedBox(height: 16),
          if (turn.acknowledged)
            const Text(
              'Esperando a que tu pareja confirme el avance.',
              textAlign: TextAlign.center,
            )
          else if (game.competitive && reveal.accepted == null)
            Text(
              turn.subject
                  ? 'Confirma si la predicción cuenta como acierto.'
                  : 'Tu pareja decidirá si tu predicción cuenta como acierto.',
              textAlign: TextAlign.center,
            ),
        ] else if (turn.ownAnswered)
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
            for (final (index, option) in turn.options.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  selected: _choice == option.id,
                  child: PillButton(
                    label: option.label,
                    leadingLabel: String.fromCharCode(65 + index),
                    primary: _choice == option.id,
                    onPressed: _busy
                        ? null
                        : () => setState(() => _choice = option.id),
                  ),
                ),
              ),
        ],
      ],
    );
  }

  Widget _response(String label, String value) => GlassCard(
    radius: 16,
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: PillaraTokens.muted)),
          const SizedBox(height: 8),
          Text(value),
        ],
      ),
    ),
  );

  Widget _results(OnlineGame game) {
    final players = game.players;
    final noRounds = game.played == 0;
    final outcome = !game.competitive
        ? 'Partida casual'
        : noRounds
        ? 'Sin resultado competitivo'
        : game.winnerId != null
        ? '${_name(game, game.winnerId!)} ganó la partida'
        : game.tied || players[0].score == players[1].score
        ? 'Empate'
        : '${(players[0].score > players[1].score ? players[0] : players[1]).name} ganó la partida';
    return Column(
      children: [
        Text(
          game.status == 'CANCELLED'
              ? 'Partida abandonada'
              : '¡Partida terminada!',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(fontSize: 35),
        ),
        if (game.status == 'COMPLETED') ...[
          const SizedBox(height: 16),
          Text(outcome, textAlign: TextAlign.center),
          const SizedBox(height: 14),
          if (game.competitive)
            for (final p in players)
              ListTile(
                title: Text(p.name),
                trailing: Text(
                  game.phased
                      ? '${p.score} de ${game.played ?? game.count}'
                      : '${p.score}',
                ),
              ),
          if (!game.phased || (game.skipped ?? 0) > 0)
            Text(
              '${game.played} jugadas · ${game.skipped} omitidas',
              style: const TextStyle(color: PillaraTokens.muted),
            ),
          if (game.details.isNotEmpty) ...[
            const SizedBox(height: 16),
            ExpansionTile(
              title: const Text('Ver detalle de respuestas'),
              subtitle: const Text('Disponible durante 24 horas'),
              children: [
                for (final detail in game.details)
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
                        _response(
                          'Respuesta de ${_name(game, detail.subjectId)}',
                          detail.answer,
                        ),
                        const SizedBox(height: 6),
                        _response(
                          'Predicción de ${_name(game, detail.predictorId)}',
                          detail.prediction,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          detail.accepted
                              ? 'Acierto · +1 punto'
                              : 'No coincidió',
                          style: const TextStyle(color: PillaraTokens.muted),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ],
    );
  }

  String _name(OnlineGame game, String id) =>
      game.players.where((player) => player.id == id).firstOrNull?.name ??
      'Jugador';
}
