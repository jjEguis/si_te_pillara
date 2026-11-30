import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../game/presentation/game_frame.dart';
import '../data/online.dart';
import '../data/online_feed.dart';

class OnlinePairPage extends StatefulWidget {
  const OnlinePairPage({
    required this.repository,
    required this.onLogin,
    required this.onRegister,
    required this.onGame,
    required this.onPlay,
    required this.onHistory,
    super.key,
  });
  final OnlineRepository repository;
  final VoidCallback onLogin, onRegister, onPlay, onHistory;
  final ValueChanged<String> onGame;

  @override
  State<OnlinePairPage> createState() => _OnlinePairPageState();
}

class _OnlinePairPageState extends State<OnlinePairPage> {
  final _code = TextEditingController();
  String? _name, _invite, _error;
  bool _paired = false,
      _busy = false,
      _loading = true,
      _refreshing = false,
      _again = false;
  List<OnlineGame> _games = [];
  OnlineFeed? _feed;
  late final _life = AppLifecycleListener(onResume: () => unawaited(_load()));

  @override
  void initState() {
    super.initState();
    _life;
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_refreshing) {
      _again = true;
      return;
    }
    _refreshing = true;
    try {
      final profile = await widget.repository.profile();
      final paired = await widget.repository.paired();
      final games = paired
          ? (await widget.repository.list()).games
          : <OnlineGame>[];
      if (!mounted) return;
      setState(() {
        _name = profile.name;
        _paired = paired;
        _games = games;
        if (paired) _invite = null;
        _error = null;
      });
      _feed ??= OnlineFeed(widget.repository, () => unawaited(_load()));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (e is OnlineError && e.code == 'UNAUTHORIZED') {
          _name = null;
          _paired = false;
          _invite = null;
          _games = [];
          _error = null;
          _feed?.dispose();
          _feed = null;
        } else {
          _error = e is OnlineError
              ? e.message
              : 'No pudimos cargar tu cuenta.';
        }
      });
    } finally {
      _refreshing = false;
      if (mounted) setState(() => _loading = false);
      if (mounted && _again) {
        _again = false;
        unawaited(_load());
      }
    }
  }

  Future<void> _do(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is OnlineError
              ? e.message
              : 'No pudimos completar la solicitud.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _feed?.dispose();
    _life.dispose();
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
      children: [
        Semantics(
          header: true,
          child: Text(
            'Pareja',
            textAlign: TextAlign.center,
            style: type.titleLarge,
          ),
        ),
        const SizedBox(height: 22),
        if (_error case final String error) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _load,
            child: const Text('Actualizar'),
          ),
        ],
        if (_loading)
          const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Cargando cuenta'),
          )
        else if (_name == null) ...[
          const Text(
            'Inicia sesión para vincular a tu pareja y jugar desde dos dispositivos.',
          ),
          const SizedBox(height: 18),
          PillButton(
            label: 'Iniciar sesión',
            primary: true,
            onPressed: widget.onLogin,
          ),
          const SizedBox(height: 10),
          PillButton(label: 'Crear cuenta', onPressed: widget.onRegister),
        ] else ...[
          Text(_name!, style: type.titleLarge),
          const SizedBox(height: 10),
          if (_paired) ...[
            const Text(
              'Tu pareja está vinculada.',
              style: TextStyle(color: PillaraTokens.muted),
            ),
            const SizedBox(height: 18),
            PillButton(
              label: 'Nueva partida en línea',
              primary: true,
              onPressed: widget.onPlay,
            ),
            const SizedBox(height: 18),
            Text('Partidas en línea', style: type.titleMedium),
            if (_games.isEmpty)
              const ListTile(
                title: Text('Por ahora no hay partidas pendientes.'),
              ),
            for (final game in _games)
              ListTile(
                title: Text(game.title),
                subtitle: Text(
                  game.status == 'WAITING'
                      ? 'Invitación pendiente'
                      : 'En curso',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => widget.onGame(game.id),
              ),
            TextButton(
              onPressed: widget.onHistory,
              child: const Text('Historial y estadísticas'),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () async {
                      if (await confirmOnline(
                            context,
                            '¿Desvincular la pareja?',
                            'Se cerrarán las partidas en curso para ambos.',
                            'Desvincular',
                          ) &&
                          mounted) {
                        await _do(() async {
                          await widget.repository.unlink();
                          await _load();
                        });
                      }
                    },
              child: const Text('Desvincular pareja'),
            ),
          ] else ...[
            const Text(
              'Comparte un código con tu pareja o usa el que te envió.',
            ),
            const SizedBox(height: 16),
            PillButton(
              label: 'Generar código',
              onPressed: _busy
                  ? null
                  : () => _do(() async {
                      final value = await widget.repository.invite();
                      if (mounted) setState(() => _invite = value);
                    }),
            ),
            if (_invite case final String value) ...[
              const SizedBox(height: 12),
              SelectableText(
                value,
                textAlign: TextAlign.center,
                style: type.titleMedium,
              ),
              TextButton(
                onPressed: () =>
                    _do(() => Clipboard.setData(ClipboardData(text: value))),
                child: const Text('Copiar código'),
              ),
              const Text(
                'Disponible por 15 minutos.',
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 22),
            TextField(
              controller: _code,
              autocorrect: false,
              enableSuggestions: false,
              decoration: gameField('Código de tu pareja'),
            ),
            const SizedBox(height: 10),
            PillButton(
              label: 'Vincular pareja',
              primary: true,
              onPressed: _busy
                  ? null
                  : () => _do(() async {
                      await widget.repository.joinCouple(_code.text.trim());
                      _code.clear();
                      await _load();
                    }),
            ),
          ],
          const SizedBox(height: 12),
          TextButton(
            onPressed: _busy
                ? null
                : () => _do(() async {
                    try {
                      await widget.repository.logout();
                    } finally {
                      await _load();
                    }
                  }),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ],
    );
  }
}

Future<bool> confirmOnline(
  BuildContext context,
  String title,
  String text,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Volver'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
