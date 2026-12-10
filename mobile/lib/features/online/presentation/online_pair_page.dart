import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:si_te_pillara/shared/widgets/pillara_icons.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/romantic_chrome_art.dart';
import '../../game/presentation/game_frame.dart';
import '../data/online.dart';
import '../data/online_feed.dart';
import 'profile_avatar.dart';

class OnlinePairPage extends StatefulWidget {
  const OnlinePairPage({
    required this.repository,
    required this.onLogin,
    required this.onRegister,
    required this.onGame,
    required this.onPlay,
    required this.onHistory,
    required this.onBack,
    super.key,
  });
  final OnlineRepository repository;
  final VoidCallback onLogin, onRegister, onPlay, onHistory, onBack;
  final ValueChanged<String> onGame;

  @override
  State<OnlinePairPage> createState() => _OnlinePairPageState();
}

class _OnlinePairPageState extends State<OnlinePairPage> {
  final _code = TextEditingController();
  OnlineProfile? _profile;
  PartnerProfile? _partner;
  int _photoRevision = 0;
  String? get _viewer => _profile?.id;
  bool get _paired => _partner != null;
  String? _invite, _error;
  bool _busy = false, _loading = true, _refreshing = false, _again = false;
  List<OnlineGame> _games = [];
  OnlineGame? _recentResult;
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
      final partner = await widget.repository.partner();
      final paired = partner != null;
      final games = paired
          ? (await widget.repository.list()).games
          : <OnlineGame>[];
      OnlineGame? recentResult;
      if (paired && games.isEmpty) {
        final latest = (await widget.repository.list(
          history: true,
          limit: 1,
        )).games.firstOrNull;
        final completedAt = latest?.completedAt;
        if (completedAt != null &&
            DateTime.now().difference(completedAt) <
                const Duration(hours: 24)) {
          recentResult = latest;
        }
      }
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _partner = partner;
        _games = games;
        _recentResult = recentResult;
        if (paired) _invite = null;
        _error = null;
      });
      _feed ??= OnlineFeed(widget.repository, () => unawaited(_load()));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (e is OnlineError && e.code == 'UNAUTHORIZED') {
          _profile = null;
          _partner = null;
          _invite = null;
          _games = [];
          _recentResult = null;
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

  Future<void> _chooseAvatar() => _do(() async {
    final photo = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      requestFullMetadata: false,
    );
    if (photo == null || !mounted) return;
    if (await photo.length() > 5 * 1024 * 1024) {
      throw const OnlineError(
        'AVATAR_TOO_LARGE',
        'Elige una foto que pese menos de 5 MB.',
      );
    }
    final bytes = await photo.readAsBytes();
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tu foto de perfil'),
        content: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox.square(
            dimension: 148,
            child: ClipOval(
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(PillaraIcons.user),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Guardar foto'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await widget.repository.uploadAvatar(bytes, photo.name);
    if (!mounted) return;
    _photoRevision++;
    await _load();
  });

  Widget _identity(OnlineProfile profile) {
    Widget portrait(String id, String name, bool hasAvatar, {Key? key}) =>
        Expanded(
          child: Column(
            children: [
              ProfileAvatar(
                key: key,
                repository: widget.repository,
                userId: id,
                name: name,
                hasAvatar: hasAvatar,
              ),
              const SizedBox(height: 10),
              Text(
                name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
    return GlassCard(
      radius: PillaraTokens.of(context).cardRadius,
      elevated: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                portrait(
                  profile.id,
                  profile.name,
                  profile.hasAvatar,
                  key: ValueKey(_photoRevision),
                ),
                if (_partner case final partner?) ...[
                  const Padding(
                    padding: EdgeInsets.fromLTRB(10, 22, 10, 0),
                    child: Icon(PillaraIcons.heart, color: PillaraTokens.pink),
                  ),
                  portrait(partner.id, partner.name, partner.hasAvatar),
                ],
              ],
            ),
            if (_paired) ...[
              const SizedBox(height: 6),
              const RomanticChromeArtView(
                RomanticChromeArt.successHearts,
                height: 78,
              ),
            ],
            const SizedBox(height: 10),
            Text(
              _paired
                  ? 'Tu pareja está vinculada.'
                  : 'Vincula a tu pareja para jugar en línea.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: PillaraTokens.muted),
            ),
          ],
        ),
      ),
    );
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
    final suggested =
        _games
            .where(
              (game) => game.status == 'WAITING'
                  ? game.createdBy != _viewer
                  : !game.phased || !game.ownFinished,
            )
            .firstOrNull ??
        _games.firstOrNull;
    return Stack(
      children: [
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Pareja',
                    textAlign: TextAlign.center,
                    style: type.displaySmall?.copyWith(fontSize: 35),
                  ),
                ),
                const SizedBox(height: 22),
                if (_error case final String error) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _load,
                    child: const Text('Actualizar'),
                  ),
                ],
                if (_loading)
                  const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando cuenta',
                    ),
                  )
                else if (_profile == null && _error == null) ...[
                  GlassCard(
                    radius: PillaraTokens.of(context).cardRadius,
                    elevated: true,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const RomanticChromeArtView(
                            RomanticChromeArt.partnerLock,
                            height: 96,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Crea tu cuenta o inicia sesión para vincular a tu pareja y jugar desde dos dispositivos.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  PillButton(
                    label: 'Iniciar sesión',
                    primary: true,
                    onPressed: widget.onLogin,
                  ),
                  const SizedBox(height: 10),
                  PillButton(
                    label: 'Crear cuenta',
                    onPressed: widget.onRegister,
                  ),
                ] else if (_profile case final profile?) ...[
                  _identity(profile),
                  const SizedBox(height: 12),
                  if (_paired) ...[
                    if (suggested != null) ...[
                      const SizedBox(height: 18),
                      GlassCard(
                        radius: PillaraTokens.of(context).cardRadius,
                        elevated: true,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(suggested.title, style: type.titleMedium),
                              const SizedBox(height: 5),
                              Text(
                                suggested.nextStep(_viewer),
                                style: const TextStyle(
                                  color: PillaraTokens.muted,
                                ),
                              ),
                              const SizedBox(height: 12),
                              PillButton(
                                label: switch (suggested.status) {
                                  'WAITING' => 'Ver invitación',
                                  'COMPLETED' => 'Ver resultado',
                                  _ => 'Retomar partida',
                                },
                                primary: true,
                                icon: PillaraIcons.arrowRight,
                                onPressed: () => widget.onGame(suggested.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    PillButton(
                      label: 'Nueva partida en línea',
                      primary: suggested == null,
                      onPressed: widget.onPlay,
                    ),
                    if (_recentResult case final result?)
                      TextButton(
                        onPressed: () => widget.onGame(result.id),
                        child: const Text('Ver último resultado'),
                      ),
                    const SizedBox(height: 18),
                    if (_games.length > 1) ...[
                      Text('Otras partidas en línea', style: type.titleMedium),
                      for (final game in _games.where(
                        (game) => game.id != suggested?.id,
                      ))
                        ListTile(
                          title: Text(game.title),
                          subtitle: Text(game.nextStep(_viewer)),
                          trailing: const Icon(PillaraIcons.caretRight),
                          onTap: () => widget.onGame(game.id),
                        ),
                    ],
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
                    const Center(
                      child: RomanticChromeArtView(
                        RomanticChromeArt.onlineHearts,
                        height: 96,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Comparte un código con tu pareja o usa el que te envió.',
                      textAlign: TextAlign.center,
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
                        onPressed: () => _do(
                          () => Clipboard.setData(ClipboardData(text: value)),
                        ),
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
                      textCapitalization: TextCapitalization.characters,
                      decoration: gameField(
                        'Código de tu pareja',
                        hint: 'K7M4XP',
                      ),
                    ),
                    const SizedBox(height: 10),
                    PillButton(
                      label: 'Vincular pareja',
                      primary: true,
                      onPressed: _busy
                          ? null
                          : () => _do(() async {
                              await widget.repository.joinCouple(
                                _code.text.trim(),
                              );
                              _code.clear();
                              await _load();
                            }),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _busy ? null : _chooseAvatar,
                    child: Text(
                      profile.hasAvatar ? 'Cambiar foto' : 'Añadir foto',
                    ),
                  ),
                  if (profile.hasUploadedAvatar)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _do(() async {
                              await widget.repository.removeAvatar();
                              if (!mounted) return;
                              _photoRevision++;
                              await _load();
                            }),
                      child: const Text('Quitar foto subida'),
                    ),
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
