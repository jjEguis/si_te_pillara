import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/pillara_icons.dart';
import '../../../shared/widgets/romantic_chrome_art.dart';
import '../../catalog/domain/catalog.dart';
import '../../catalog/presentation/category_art.dart';
import '../../monetization/data/free_samples.dart';
import '../../monetization/data/premium_catalog.dart';
import '../../monetization/domain/premium_categories.dart';
import '../../monetization/presentation/monetization_scope.dart';
import '../../monetization/presentation/paywall_sheet.dart';
import '../../online/data/online.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';

typedef _SetupCategory = ({CategoryId id, String title, String? serverId});

class GameSetupPage extends StatefulWidget {
  const GameSetupPage({
    required this.repository,
    required this.onBack,
    required this.onStart,
    required this.online,
    required this.onRemote,
    required this.onPair,
    this.startOnline = false,
    this.startRoulette = false,
    this.categoryId,
    this.initialStep = 0,
    super.key,
  });

  final CatalogRepository repository;
  final VoidCallback onBack;
  final ValueChanged<LocalGame> onStart;
  final String? categoryId;
  final int initialStep;
  final OnlineRepository online;
  final ValueChanged<OnlineGame> onRemote;
  final VoidCallback onPair;
  final bool startOnline, startRoulette;

  @override
  State<GameSetupPage> createState() => _GameSetupPageState();
}

class _GameSetupPageState extends State<GameSetupPage> {
  static const _kind = QuestionKind.multiple;
  static const _lastStep = 3;

  late Future<List<GameCategory>> _catalog = widget.repository.loadCategories();
  final _first = TextEditingController();
  final _second = TextEditingController();
  final _code = TextEditingController();
  final _createKeys = <String, String>{};
  final _wheelKey = GlobalKey<_CategoryWheelState>();

  late var _online = widget.startOnline;
  late var _roulette = widget.startOnline && widget.startRoulette;
  int _step = 0;
  CategoryId? _category;
  String? _error, _landed;
  bool _starting = false, _spinning = false;

  OnlineProfile? _profile;
  PartnerProfile? _partner;
  bool _pairLoading = false, _pairLoaded = false, _pairBusy = false;
  bool _inviteOpen = false, _codeOpen = false;
  String? _invite, _pairError;

  late final _premiumCatalog = PremiumCatalog(widget.online);
  late final _samples = FreeSamples();

  Future<List<_SetupCategory>>? _shownCatalog;

  @override
  void initState() {
    super.initState();
    if (widget.categoryId != null) {
      _step = 2;
    } else if (widget.initialStep > 0) {
      _step = widget.initialStep.clamp(0, 3);
      if (_step == 1 && _online) unawaited(_loadPairing());
    }
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<List<_SetupCategory>> _categories() async {
    if (_online) return widget.online.categories(_kind);
    return [
      for (final category in await _catalog)
        (id: category.id, title: category.title, serverId: null),
    ];
  }

  void _refreshCatalog() {
    _shownCatalog = _categories();
  }

  void _go(int step) {
    if (_starting) return;
    setState(() {
      _step = step.clamp(0, _lastStep);
      _error = null;
    });
    if (_step == 1 && _online && !_pairLoaded) unawaited(_loadPairing());
  }

  void _back() {
    if (_starting) return;
    if (_roulette) {
      _closeRoulette();
      return;
    }
    if (_step > 0) {
      _go(_step - 1);
      return;
    }
    widget.onBack();
  }

  void _chooseOnline(bool online) {
    if (_starting || _online == online) return;
    setState(() {
      _online = online;
      _category = null;
      _error = null;
    });
    _refreshCatalog();
    if (online && _step == 1 && !_pairLoaded) unawaited(_loadPairing());
  }

  Future<void> _loadPairing() async {
    if (_pairLoading) return;
    setState(() {
      _pairLoading = true;
      _pairError = null;
    });
    try {
      final profile = await widget.online.profile();
      final partner = await widget.online.partner();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _partner = partner;
        _pairLoaded = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (e is OnlineError && e.code == 'UNAUTHORIZED') {
          _profile = null;
          _partner = null;
          _pairLoaded = true;
        } else {
          _pairError = e is OnlineError
              ? e.message
              : 'No pudimos cargar tu cuenta.';
        }
      });
    } finally {
      if (mounted) setState(() => _pairLoading = false);
    }
  }

  Future<void> _invitePartner() async {
    setState(() {
      _pairBusy = true;
      _pairError = null;
      _inviteOpen = true;
    });
    try {
      final value = await widget.online.invite();
      if (mounted) setState(() => _invite = value);
    } catch (e) {
      if (mounted) {
        setState(
          () => _pairError = e is OnlineError
              ? e.message
              : 'No pudimos generar la invitación.',
        );
      }
    } finally {
      if (mounted) setState(() => _pairBusy = false);
    }
  }

  Future<void> _joinPartner() async {
    final code = _code.text.trim();
    if (code.isEmpty) {
      setState(() => _pairError = 'Introduce el código de tu pareja.');
      return;
    }
    setState(() {
      _pairBusy = true;
      _pairError = null;
    });
    try {
      await widget.online.joinCouple(code);
      _code.clear();
      await _loadPairing();
    } catch (e) {
      if (mounted) {
        setState(
          () => _pairError = e is OnlineError
              ? e.message
              : 'No pudimos vincular la pareja.',
        );
      }
    } finally {
      if (mounted) setState(() => _pairBusy = false);
    }
  }

  /// La ruleta ya eligió: arranca la partida sin volver a la selección.
  Future<void> _useLandedCategory(List<_SetupCategory> sectors) async {
    final selected = sectors
        .where((sector) => sector.id == _category)
        .firstOrNull;
    if (selected == null) return;
    setState(() {
      _roulette = false;
      _error = null;
    });
    await _start(selected);
  }

  void _closeRoulette() {
    if (_starting) return;
    setState(() {
      _roulette = false;
      _step = 2;
      _error = null;
      _landed = null;
    });
  }

  Future<void> _createRemote(
    CategoryId? category, {
    List<_SetupCategory> sectors = const [],
  }) async {
    if (_starting) return;
    setState(() {
      _starting = true;
      _error = null;
      _landed = null;
    });
    final config = '${category?.name ?? 'roulette'}/${_kind.name}';
    final key = _createKeys.putIfAbsent(config, commandKey);
    try {
      final game = await widget.online.create(category, _kind, key);
      if (!mounted) return;
      if (category == null) {
        final target = sectors.indexWhere(
          (sector) => sector.serverId == game.categoryId,
        );
        final reduceMotion = MediaQuery.disableAnimationsOf(context);
        if (target >= 0) {
          if (!reduceMotion) setState(() => _spinning = true);
          await _wheelKey.currentState?.spinTo(target);
        }
        if (!mounted) return;
        setState(() {
          _spinning = false;
          _landed = game.title;
        });
        if (!MediaQuery.disableAnimationsOf(context)) {
          await Future<void>.delayed(const Duration(milliseconds: 450));
        }
      }
      if (mounted) widget.onRemote(game);
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is OnlineError
              ? e.message
              : 'No pudimos crear la partida en línea.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _starting = false;
          _spinning = false;
        });
      }
    }
  }

  Future<void> _spinLocal(List<_SetupCategory> sectors) async {
    if (_starting || sectors.isEmpty) return;
    final premium =
        MonetizationScope.maybeOf(context)?.premium.premium ?? false;
    final allowed = [
      for (var index = 0; index < sectors.length; index++)
        if (premium || !sectors[index].id.requiresPremium) index,
    ];
    if (allowed.isEmpty) return;
    final target = allowed[math.Random().nextInt(allowed.length)];
    setState(() {
      _starting = true;
      _spinning = true;
      _error = null;
      _landed = null;
    });
    await _wheelKey.currentState?.spinTo(target);
    if (!mounted) return;
    setState(() {
      _spinning = false;
      _starting = false;
      _landed = sectors[target].title;
      _category = sectors[target].id;
    });
  }

  Future<void> _start(_SetupCategory selected) async {
    if (_starting) return;
    final category = selected.id;
    if (_online) {
      await _createRemote(category);
      return;
    }
    final first = _first.text.trim().isEmpty ? 'Jugador 1' : _first.text.trim();
    final second = _second.text.trim().isEmpty
        ? 'Jugador 2'
        : _second.text.trim();
    if (first.toLowerCase() == second.toLowerCase()) {
      setState(
        () => _error = 'Elige nombres distintos para distinguir los turnos.',
      );
      return;
    }
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final (:questions, :count) = await _localQuestions(category);
      if (!mounted) return;
      final chosen = selectQuestions(
        questions.toList()..shuffle(),
        _kind,
        count,
      );
      if (chosen.length != count || count == 0) {
        setState(
          () => _error = 'Esta categoría no tiene suficientes preguntas. Elige otra categoría.',
        );
        return;
      }
      widget.onStart(
        LocalGame(
          first: first,
          second: second,
          mode: GameMode.competitive,
          questions: chosen,
          categoryTitle: selected.title,
          questionKind: _kind,
        ),
      );
    } on PremiumRequired {
      if (mounted) showPaywall(context, onLogin: widget.onPair);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'No pudimos cargar las preguntas. Inténtalo de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  /// Preguntas disponibles para una partida local y cuántas se juegan.
  /// Las categorías premium usan el catálogo de la API y, sin el plan, la
  /// muestra diaria.
  Future<({List<CatalogQuestion> questions, int count})> _localQuestions(
    CategoryId category,
  ) async {
    if (!category.requiresPremium) {
      return (
        questions: await widget.repository.loadQuestions(category),
        count: roundCount,
      );
    }
    final premium =
        MonetizationScope.maybeOf(context)?.premium.premium ?? false;
    final loaded = await _premiumCatalog.load(category, premium: premium);
    if (premium) return (questions: loaded.questions, count: roundCount);
    final remaining = await _samples.remaining(category);
    if (remaining <= 0) throw const PremiumRequired();
    final questions = loaded.questions
        .take(math.min(remaining, category.dailyPreview))
        .toList();
    await _samples.consume(category, questions.length);
    return (questions: questions, count: questions.length);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<_SetupCategory>>(
    future: _shownCatalog ??= _categories(),
    builder: (context, snapshot) {
      final categories = snapshot.connectionState == ConnectionState.done
          ? snapshot.data ?? <_SetupCategory>[]
          : <_SetupCategory>[];
      final catalogStatus = _catalogStatus(snapshot, categories);
      if (_roulette) return _rouletteView(categories, catalogStatus);
      final selected =
          categories
              .where((category) => category.id == _category)
              .firstOrNull ??
          categories
              .where((category) => category.id.name == widget.categoryId)
              .firstOrNull ??
          categories.firstOrNull;
      return Scaffold(
        body: AmbientBackground(
          child: SafeArea(
            minimum: const EdgeInsets.only(top: 16, bottom: 14),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: PillaraTokens.of(context).pageInset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.only(top: 18, bottom: 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_error case final String error) ...[
                                Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    error,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                              ],
                              if (_step == 0)
                                _modalityStep()
                              else if (_step == 1)
                                _online ? _pairStep() : _playersStep()
                              else if (_step == 2)
                                _categoriesStep(categories, catalogStatus)
                              else
                                _summaryStep(selected),
                            ],
                          ),
                        ),
                      ),
                      _footer(selected),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _header() {
    final amount = _step + 1;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: _back,
              tooltip: 'Volver',
              icon: const Icon(PillaraIcons.arrowLeft),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: 'Si te pillara',
                  children: const [
                    TextSpan(
                      text: '.',
                      style: TextStyle(color: PillaraTokens.pink),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Playfair Display',
                  fontSize: 23,
                  color: PillaraTokens.ink,
                ),
              ),
            ),
            SizedBox(
              width: 48,
              child: Text(
                '$amount/4',
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: PillaraTokens.muted,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _StepProgress(value: amount / 4),
      ],
    );
  }

  Widget _intro(String title, String subtitle) => Column(
    children: [
      const SizedBox(height: 8),
      _StepChip(label: _stepLabel),
      const SizedBox(height: 14),
      Semantics(
        header: true,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displaySmall
              ?.copyWith(fontSize: 34, height: 1.08),
        ),
      ),
      const SizedBox(height: 8),
      Text(
        subtitle,
        textAlign: TextAlign.center,
        style: const TextStyle(color: PillaraTokens.muted),
      ),
      const SizedBox(height: 22),
    ],
  );

  String get _stepLabel => switch (_step) {
    0 => 'Paso 1 · Modalidad',
    1 => _online ? 'Paso 2 · Vinculación' : 'Paso 2 · Jugadores',
    2 => 'Paso 3 · Categorías',
    _ => 'Paso 4 · Resumen',
  };

  Widget _modalityStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _intro('¿Cómo quieren jugar?', 'Elijan cómo compartir esta partida.'),
      _ModalityCard(
        art: RomanticChromeArt.onlineHearts,
        title: 'Online',
        subtitle: 'En línea: cada uno desde su dispositivo.',
        selected: _online,
        onTap: () => _chooseOnline(true),
      ),
      const SizedBox(height: 12),
      _ModalityCard(
        art: RomanticChromeArt.onlinePhone,
        title: 'Local',
        subtitle: 'Juegan en el mismo dispositivo.',
        selected: !_online,
        onTap: () => _chooseOnline(false),
      ),
    ],
  );

  Widget _pairStep() {
    final paired = _partner != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _intro(
          'Una partida, dos corazones.',
          paired
              ? 'Ya están conectados para jugar juntos.'
              : 'Conecten su cuenta para jugar juntos.',
        ),
        if (_pairLoading)
          const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Cargando vinculación',
            ),
          )
        else ...[
          Center(
            child: RomanticChromeArtView(
              paired
                  ? RomanticChromeArt.successHearts
                  : RomanticChromeArt.onlineHearts,
              height: paired ? 150 : 168,
            ),
          ),
          const SizedBox(height: 16),
          if (_pairError case final String error) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_profile == null)
            GlassCard(
              radius: PillaraTokens.of(context).cardRadius,
              elevated: true,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Text(
                      'Inicia sesión o crea tu cuenta para vincular a tu pareja.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 14),
                    PillButton(
                      label: 'Ir a mi cuenta',
                      icon: PillaraIcons.arrowRight,
                      primary: true,
                      onPressed: widget.onPair,
                    ),
                  ],
                ),
              ),
            )
          else if (paired) ...[
            GlassCard(
              radius: PillaraTokens.of(context).cardRadius,
              elevated: true,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const RomanticChromeArtView(
                      RomanticChromeArt.successCheck,
                      height: 44,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${_profile!.name} y ${_partner!.name} están vinculados.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            PillButton(
              label: 'Nueva partida en línea',
              icon: PillaraIcons.arrowRight,
              primary: true,
              onPressed: () => _go(2),
            ),
          ] else ...[
            _ActionTile(
              art: RomanticChromeArt.invitationEnvelope,
              title: 'Invitar a mi pareja',
              subtitle: 'Genera un código para que se una a la partida.',
              onTap: _pairBusy ? null : _invitePartner,
            ),
            if (_inviteOpen) ...[
              const SizedBox(height: 10),
              GlassCard(
                radius: 18,
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      if (_invite case final String value) ...[
                        SelectableText(
                          value,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        TextButton(
                          onPressed: () =>
                              Clipboard.setData(ClipboardData(text: value)),
                          child: const Text('Copiar código'),
                        ),
                        const Text(
                          'Disponible por 15 minutos.',
                          textAlign: TextAlign.center,
                        ),
                      ] else
                        const Text('Generando invitación…'),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            _ActionTile(
              art: RomanticChromeArt.invitationQr,
              title: 'Tengo un código',
              subtitle: 'Introduce el código que te compartió tu pareja.',
              onTap: _pairBusy
                  ? null
                  : () => setState(() => _codeOpen = !_codeOpen),
            ),
            if (_codeOpen) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _code,
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.characters,
                decoration: gameField('Código de tu pareja', hint: 'K7M4XP'),
              ),
              const SizedBox(height: 10),
              PillButton(
                label: 'Vincular pareja',
                icon: PillaraIcons.link,
                primary: true,
                onPressed: _pairBusy ? null : _joinPartner,
              ),
            ],
            const SizedBox(height: 8),
            TextButton(
              onPressed: _pairBusy ? null : widget.onPair,
              child: const Text('Gestionar cuenta y pareja'),
            ),
          ],
        ],
      ],
    );
  }

  Widget _playersStep() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _intro('¿Quiénes van a jugar?', 'Esta partida es de dos.'),
      const Center(
        child: RomanticChromeArtView(
          RomanticChromeArt.localTwoPlayers,
          height: 168,
        ),
      ),
      const SizedBox(height: 16),
      _PlayerRow(
        controller: _first,
        label: 'Jugador 1',
        hint: 'Nombre del jugador 1',
      ),
      const SizedBox(height: 10),
      _PlayerRow(
        controller: _second,
        label: 'Jugador 2',
        hint: 'Nombre del jugador 2',
      ),
    ],
  );

  Widget _categoriesStep(
    List<_SetupCategory> categories,
    Widget? catalogStatus,
  ) {
    if (catalogStatus != null) return catalogStatus;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _intro(
          '¿Qué quieren descubrir?',
          'Elijan sus categorías o dejen que la ruleta los sorprenda.',
        ),
        GlassCard(
          radius: PillaraTokens.of(context).cardRadius,
          elevated: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    Text(
                      'La ruleta del amor',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const _MiniChip(label: 'Modo aleatorio'),
                  ],
                ),
                const SizedBox(height: 4),
                const RomanticChromeArtView(
                  RomanticChromeArt.categoryRoulette,
                  height: 148,
                ),
                const Text(
                  '¿No saben qué elegir? Dejen que la ruleta seleccione una categoría por ustedes.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: PillaraTokens.muted, height: 1.35),
                ),
                const SizedBox(height: 12),
                PillButton(
                  label: 'Girar la ruleta',
                  icon: PillaraIcons.sparkle,
                  primary: true,
                  onPressed: _starting
                      ? null
                      : () => setState(() {
                          _roulette = true;
                          _error = null;
                        }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'O ELIJAN MANUALMENTE',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: PillaraTokens.muted, letterSpacing: 1.4),
        ),
        const SizedBox(height: 10),
        for (var index = 0; index < categories.length; index += 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _categoryTile(categories[index])),
                const SizedBox(width: 10),
                Expanded(
                  child: index + 1 < categories.length
                      ? _categoryTile(categories[index + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (index + 2 < categories.length) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _categoryTile(_SetupCategory category) => _CategoryTile(
    category: category,
    locked:
        category.id.requiresPremium &&
        !(MonetizationScope.maybeOf(context)?.premium.premium ?? false),
    selected: _category == category.id,
    onTap: _starting
        ? null
        : () => setState(() {
            _category = category.id;
            _error = null;
          }),
  );

  Widget _summaryStep(_SetupCategory? selected) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _intro('Todo listo para jugar.', 'Revisen la partida antes de comenzar.'),
      const Center(
        child: RomanticChromeArtView(
          RomanticChromeArt.successHearts,
          height: 132,
        ),
      ),
      const SizedBox(height: 14),
      GlassCard(
        radius: PillaraTokens.of(context).cardRadius,
        elevated: true,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              _SummaryRow(
                icon: _online ? PillaraIcons.globe : PillaraIcons.house,
                label: 'Modalidad',
                value: _online ? 'Online' : 'Local',
              ),
              _SummaryRow(
                icon: PillaraIcons.users,
                label: 'Jugadores',
                value: _online
                    ? '${_profile?.name ?? 'Tú'} y ${_partner?.name ?? 'tu pareja'}'
                    : '${_first.text.trim().isEmpty ? 'Jugador 1' : _first.text.trim()} y ${_second.text.trim().isEmpty ? 'Jugador 2' : _second.text.trim()}',
              ),
              _SummaryRow(
                icon: PillaraIcons.squaresFour,
                label: 'Categoría',
                value: selected?.title ?? 'Por elegir',
              ),
              if (!_online &&
                  selected != null &&
                  selected.id.requiresPremium &&
                  !(MonetizationScope.maybeOf(context)?.premium.premium ??
                      false)) ...[
                const _SummaryRow(
                  icon: PillaraIcons.sparkle,
                  label: 'Muestra gratis',
                  value: 'Pocas preguntas por día',
                ),
                TextButton(
                  onPressed: () => showPaywall(context, onLogin: widget.onPair),
                  child: const Text('Desbloquear Premium'),
                ),
              ] else
                const _SummaryRow(
                  icon: PillaraIcons.clock,
                  label: 'Rondas',
                  value: '10 rondas',
                ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _footer(_SetupCategory? selected) {
    final canContinue = switch (_step) {
      0 => true,
      1 => _online ? _partner != null : true,
      2 => selected != null,
      _ => selected != null,
    };
    final label = switch (_step) {
      0 || 1 || 2 => _starting ? 'Preparando partida…' : 'Continuar',
      _ => _starting ? 'Preparando partida…' : 'Comenzar',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_step == 1 && _online && _partner == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'Vincula a tu pareja para continuar.',
              textAlign: TextAlign.center,
              style: TextStyle(color: PillaraTokens.muted),
            ),
          ),
        PillButton(
          label: label,
          icon: PillaraIcons.arrowRight,
          primary: true,
          onPressed: !canContinue || _starting
              ? null
              : () {
                  if (_step < _lastStep) {
                    if (_step == 2 && selected != null) {
                      _category ??= selected.id;
                    }
                    _go(_step + 1);
                  } else if (selected != null) {
                    _start(selected);
                  }
                },
        ),
        if (_step > 0) ...[
          const SizedBox(height: 8),
          PillButton(
            label: 'Volver',
            onPressed: _starting ? null : _back,
            glass: true,
          ),
        ],
      ],
    );
  }

  Widget? _catalogStatus(
    AsyncSnapshot<List<_SetupCategory>> snapshot,
    List<_SetupCategory> categories,
  ) {
    if (snapshot.hasError) {
      return TextButton(
        onPressed: () => setState(() {
          if (!_online) _catalog = widget.repository.loadCategories();
          _refreshCatalog();
        }),
        child: const Text('No pudimos cargar las categorías. Reintentar'),
      );
    }
    if (snapshot.connectionState != ConnectionState.done) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        return const Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Cargando categorías',
          ),
        );
      }
      return Center(
        child: Semantics(
          liveRegion: true,
          child: const Text('Cargando categorías…'),
        ),
      );
    }
    if (categories.isEmpty) {
      return const Text(
        'No hay categorías con suficientes preguntas de este tipo.',
      );
    }
    return null;
  }

  Widget _rouletteView(List<_SetupCategory> sectors, Widget? catalogStatus) {
    final viewport = MediaQuery.sizeOf(context);
    final spareHeight = (viewport.height - 620).clamp(0.0, 240.0);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
    final wheelSpacing = largeText ? 20.0 : 20 + spareHeight * .3;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _closeRoulette();
      },
      child: GameFrame(
        title: 'Ruleta de categorías',
        adaptiveHeader: true,
        onBack: _closeRoulette,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: math.min(348, viewport.height * .5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Deja que el azar elija el tema de su próxima partida.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: PillaraTokens.muted),
                ),
                SizedBox(height: wheelSpacing),
                if (catalogStatus != null)
                  catalogStatus
                else ...[
                  _CategoryWheel(key: _wheelKey, categories: sectors),
                  if (_error case final String error)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                  SizedBox(height: wheelSpacing),
                  if (_landed case final String title) ...[
                    if (_category case final CategoryId landedId)
                      Center(
                        child: CategoryEmblem(category: landedId, size: 54),
                      ),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (!_online) ...[
                      const SizedBox(height: 14),
                      PillButton(
                        label: 'Usar esta categoría',
                        primary: true,
                        onPressed: () => _useLandedCategory(sectors),
                      ),
                    ],
                  ] else
                    Semantics(
                      liveRegion: _starting,
                      child: PillButton(
                        label: _spinning
                            ? 'Girando…'
                            : _starting
                            ? 'Preparando partida…'
                            : 'Girar ruleta',
                        icon: PillaraIcons.diceFive,
                        primary: true,
                        onPressed: _starting
                            ? null
                            : () => _online
                                  ? _createRemote(null, sectors: sectors)
                                  : _spinLocal(sectors),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Progreso de la configuración',
    value: '${(value * 100).round()} %',
    child: ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: ColoredBox(
        color: PillaraTokens.elevated,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: FractionallySizedBox(
            widthFactor: value.clamp(0, 1),
            child: const DecoratedBox(
              decoration: BoxDecoration(gradient: PillaraTokens.action),
              child: SizedBox(height: 5),
            ),
          ),
        ),
      ),
    ),
  );
}

class _StepChip extends StatelessWidget {
  const _StepChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: PillaraTokens.surface,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: PillaraTokens.border),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Text(
        label,
        style: const TextStyle(fontSize: 12, color: PillaraTokens.muted),
      ),
    ),
  );
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: PillaraTokens.pink.withValues(alpha: .16),
      borderRadius: BorderRadius.circular(999),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, color: PillaraTokens.pink),
      ),
    ),
  );
}

class _ModalityCard extends StatelessWidget {
  const _ModalityCard({
    required this.art,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final RomanticChromeArt art;
  final String title, subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$title. $subtitle',
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : PillaraTokens.cardMotion,
        padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected
                ? PillaraTokens.pink.withValues(alpha: .8)
                : PillaraTokens.border,
            width: selected ? 1.5 : 1,
          ),
          gradient: selected
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xcc5b3249), Color(0xcc2b1e2d)],
                )
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xaa3a2a3b), Color(0xaa201923)],
                ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: PillaraTokens.pink.withValues(alpha: .18),
                    blurRadius: 22,
                    spreadRadius: -6,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            RomanticChromeArtView(art, height: 96),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: PillaraTokens.muted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? PillaraIcons.checkCircle : PillaraIcons.circleHalf,
              color: selected ? PillaraTokens.pink : PillaraTokens.muted,
              size: 22,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.art,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final RomanticChromeArt art;
  final String title, subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: GlassCard(
        radius: 20,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
          child: Row(
            children: [
              RomanticChromeArtView(art, height: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: PillaraTokens.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                PillaraIcons.caretRight,
                color: PillaraTokens.muted,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({
    required this.controller,
    required this.label,
    required this.hint,
  });

  final TextEditingController controller;
  final String label, hint;

  @override
  Widget build(BuildContext context) => GlassCard(
    radius: 18,
    elevated: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
      child: Row(
        children: [
          const Icon(PillaraIcons.user, color: PillaraTokens.pink, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              maxLength: 24,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: label,
                hintText: hint,
                counterText: '',
                border: InputBorder.none,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => Icon(
              PillaraIcons.checkCircle,
              color: value.text.trim().isEmpty
                  ? PillaraTokens.muted
                  : PillaraTokens.pink,
              size: 20,
            ),
          ),
        ],
      ),
    ),
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
    this.locked = false,
  });

  final _SetupCategory category;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: category.title,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : PillaraTokens.cardMotion,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? PillaraTokens.pink.withValues(alpha: .85)
                : PillaraTokens.border,
            width: selected ? 1.5 : 1,
          ),
          color: selected
              ? PillaraTokens.pink.withValues(alpha: .10)
              : PillaraTokens.surface.withValues(alpha: .7),
        ),
        child: Row(
          children: [
            CategoryEmblem(category: category.id, size: 42),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                category.title,
                style: const TextStyle(fontSize: 13, height: 1.25),
              ),
            ),
            if (selected)
              const Icon(
                PillaraIcons.check,
                color: PillaraTokens.pink,
                size: 16,
              )
            else if (locked)
              const Icon(
                PillaraIcons.lock,
                color: PillaraTokens.muted,
                size: 15,
              ),
          ],
        ),
      ),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Icon(icon, size: 20, color: PillaraTokens.pink),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: PillaraTokens.muted,
                  letterSpacing: .6,
                ),
              ),
              Text(value, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CategoryWheel extends StatefulWidget {
  const _CategoryWheel({required super.key, required this.categories});

  final List<_SetupCategory> categories;

  @override
  State<_CategoryWheel> createState() => _CategoryWheelState();
}

class _CategoryWheelState extends State<_CategoryWheel>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );
  double _from = 0, _to = 0;

  Future<void> spinTo(int index) async {
    _from = _rotation;
    final landing = -index * 2 * math.pi / widget.categories.length;
    final distance = (landing - _from) % (2 * math.pi);
    _to = _from + 4 * math.pi + distance;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
      return;
    }
    try {
      await _controller.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
  }

  double get _rotation =>
      _from + (_to - _from) * Curves.easeOutCubic.transform(_controller.value);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label:
        'Categorías de la ruleta: ${widget.categories.map((category) => category.title).join(', ')}',
    excludeSemantics: true,
    child: AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final diameter = constraints.maxWidth;
          final hubSize = diameter * .245;
          final iconRadius = (diameter / 2 - _WheelPainter.inset) * .65;
          final iconSize = diameter * .12;
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: PillaraTokens.pink.withValues(alpha: .18),
                        blurRadius: 20,
                        spreadRadius: -12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: Transform.rotate(angle: _rotation, child: child),
                      ),
                      for (final (index, category) in widget.categories.indexed)
                        Transform.translate(
                          offset: Offset.fromDirection(
                            -math.pi / 2 +
                                index * 2 * math.pi / widget.categories.length +
                                _rotation,
                            iconRadius,
                          ),
                          child: CategoryEmblem(
                            category: category.id,
                            size: iconSize,
                          ),
                        ),
                    ],
                  ),
                  child: CustomPaint(painter: _WheelPainter(widget.categories)),
                ),
              ),
              SizedBox.square(
                dimension: hubSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: PillaraTokens.selectionGlass,
                    border: Border.all(
                      color: const Color(0xffdca6bd),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x60241625),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Icon(
                    PillaraIcons.heart,
                    size: hubSize * .42,
                    color: const Color(0xffffc4db),
                  ),
                ),
              ),
              const Positioned(
                top: 0,
                child: CustomPaint(
                  painter: _WheelPointer(),
                  size: Size(28, 28),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

const _sectorShades = [
  Color(0xff8d4567),
  Color(0xff5f5698),
  Color(0xff83427d),
  Color(0xff815348),
  Color(0xffa36950),
  Color(0xff7b4376),
];

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.categories);

  static const inset = 10.0;

  final List<_SetupCategory> categories;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - inset;
    final disk = Rect.fromCircle(center: center, radius: radius);
    final sweep = 2 * math.pi / categories.length;
    final divider = Paint()
      ..color = const Color(0x8ee9a9c7)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    for (final (index, category) in categories.indexed) {
      final start = -math.pi / 2 + (index - .5) * sweep;
      final shade = _sectorShades[category.id.index];
      final wedge = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(disk, start, sweep, false)
        ..close();
      canvas.drawPath(
        wedge,
        Paint()
          ..shader = RadialGradient(
            colors: [
              PillaraTokens.elevated,
              Color.lerp(shade, PillaraTokens.background, .26)!,
              shade,
            ],
            stops: const [.05, .68, 1],
          ).createShader(disk),
      );
      canvas.drawPath(wedge, divider);
    }
    canvas.drawCircle(
      center,
      radius - 2.5,
      Paint()
        ..color = const Color(0x59f4a7ce)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xffecb8d1), Color(0xff9b5b88), Color(0xffe8a17f)],
        ).createShader(disk)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) =>
      oldDelegate.categories != categories;
}

class _WheelPointer extends CustomPainter {
  const _WheelPointer();

  @override
  void paint(Canvas canvas, Size size) {
    final tip = Path()
      ..moveTo(3, 2)
      ..lineTo(size.width - 3, 2)
      ..lineTo(size.width / 2, size.height - 2)
      ..close();
    canvas.drawPath(tip, Paint()..color = PillaraTokens.peach);
    canvas.drawPath(
      tip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2
        ..color = const Color(0xffffe4ce),
    );
  }

  @override
  bool shouldRepaint(_WheelPointer oldDelegate) => false;
}
