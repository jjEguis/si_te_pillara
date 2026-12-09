import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/sliding_segments.dart';
import '../../catalog/domain/catalog.dart';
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
    super.key,
  });

  final CatalogRepository repository;
  final VoidCallback onBack;
  final ValueChanged<LocalGame> onStart;
  final String? categoryId;
  final OnlineRepository online;
  final ValueChanged<OnlineGame> onRemote;
  final VoidCallback onPair;
  final bool startOnline, startRoulette;

  @override
  State<GameSetupPage> createState() => _GameSetupPageState();
}

class _GameSetupPageState extends State<GameSetupPage> {
  late Future<List<GameCategory>> _catalog = widget.repository.loadCategories();
  final _first = TextEditingController();
  final _second = TextEditingController();
  late var _online = widget.startOnline;
  final _createKeys = <String, String>{};
  var _starting = false;
  late var _roulette = widget.startOnline && widget.startRoulette;
  var _spinning = false;
  final _wheelKey = GlobalKey<_CategoryWheelState>();
  String? _landed;

  Future<List<_SetupCategory>> _categories() async {
    if (_online) return widget.online.categories(_kind);
    return [
      for (final category in await _catalog)
        (id: category.id, title: category.title, serverId: null),
    ];
  }

  Future<List<_SetupCategory>>? _shownCatalog;

  void _refreshCatalog() {
    _shownCatalog = _categories();
  }

  static const _kind = QuestionKind.multiple;
  CategoryId? _category;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _closeRoulette() {
    if (_starting) return;
    setState(() {
      _roulette = false;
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
      if (mounted) {
        widget.onRemote(game);
      }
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
    final target = math.Random().nextInt(sectors.length);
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
      final catalog = await widget.repository.loadQuestions(category);
      if (!mounted) return;
      final questions = selectQuestions(
        catalog.toList()..shuffle(),
        _kind,
        roundCount,
      );
      if (questions.length != roundCount) {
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
          questions: questions,
          categoryTitle: selected.title,
          questionKind: _kind,
        ),
      );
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
              .where(
                (category) =>
                    category.id == _category ||
                    (_category == null &&
                        category.id.name == widget.categoryId),
              )
              .firstOrNull ??
          categories.firstOrNull;
      return GameFrame(
        title: 'Nueva partida',
        onBack: widget.onBack,
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error case final String error)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ),
            PillButton(
              label: _starting ? 'Cargando preguntas…' : 'Comenzar',
              icon: Icons.arrow_forward_rounded,
              primary: true,
              onPressed: _starting || selected == null
                  ? null
                  : () => _start(selected),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '¿Dónde van a jugar?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            SlidingSegments<bool>(
              options: const [
                (value: false, label: 'En este teléfono'),
                (value: true, label: 'En línea'),
              ],
              selected: _online,
              onSelect: _starting
                  ? null
                  : (online) => setState(() {
                      _online = online;
                      _error = null;
                      _refreshCatalog();
                    }),
            ),
            const SizedBox(height: 20),
            if (_online)
              TextButton(
                onPressed: _starting ? null : widget.onPair,
                child: const Text('Gestionar cuenta y pareja'),
              ),
            InputDecorator(
              decoration: gameField('Tipo de preguntas'),
              child: Text(_kind.label),
            ),
            const SizedBox(height: 16),
            if (catalogStatus != null)
              catalogStatus
            else
              AbsorbPointer(
                absorbing: _starting,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SlidingSegments<bool>(
                      options: const [
                        (value: false, label: 'Elegir categoría'),
                        (value: true, label: 'Ruleta'),
                      ],
                      selected: false,
                      onSelect: _starting
                          ? null
                          : (roulette) => setState(() {
                              _roulette = roulette;
                              _error = null;
                            }),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<CategoryId>(
                      key: ValueKey((selected!.id, _online)),
                      initialValue: selected.id,
                      isExpanded: true,
                      decoration: gameField(
                        'Categoría',
                        icon: Icons.favorite_border_rounded,
                      ),
                      items: [
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(category.title),
                          ),
                      ],
                      onChanged: _starting
                          ? null
                          : (category) => setState(() {
                              _category = category;
                              _error = null;
                            }),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 17,
                          color: PillaraTokens.muted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '10 rondas · Responde y luego adivina',
                            style: TextStyle(color: PillaraTokens.muted),
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _online
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(top: 18),
                              child: GlassCard(
                                radius: PillaraTokens.of(context).cardRadius,
                                elevated: true,
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.group_outlined,
                                            size: 20,
                                            color: PillaraTokens.pink,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              '¿Quiénes juegan?',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .titleMedium,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 9),
                                      TextField(
                                        controller: _first,
                                        maxLength: 24,
                                        decoration: gameField(
                                          'Nombre del jugador 1',
                                          hint: 'Jugador 1',
                                          icon: Icons.person_outline_rounded,
                                        ).copyWith(counterText: ''),
                                        textInputAction: TextInputAction.next,
                                      ),
                                      const SizedBox(height: 10),
                                      TextField(
                                        controller: _second,
                                        maxLength: 24,
                                        decoration: gameField(
                                          'Nombre del jugador 2',
                                          hint: 'Jugador 2',
                                          icon: Icons.person_outline_rounded,
                                        ).copyWith(counterText: ''),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );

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
                        onPressed: _closeRoulette,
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
                        icon: Icons.casino_outlined,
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
          final iconSize = diameter * .105;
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
                          child: Icon(
                            _faces[category.id.index].icon,
                            color: _faces[category.id.index].light,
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
                    Icons.favorite_rounded,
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

const _faces = [
  (
    icon: Icons.favorite_border_rounded,
    shade: Color(0xff8d4567),
    light: Color(0xffffc5dd),
  ),
  (
    icon: Icons.psychology_outlined,
    shade: Color(0xff5f5698),
    light: Color(0xffeee0ff),
  ),
  (
    icon: Icons.local_fire_department_outlined,
    shade: Color(0xff83427d),
    light: Color(0xffffc2ef),
  ),
  (
    icon: Icons.nightlight_outlined,
    shade: Color(0xff815348),
    light: Color(0xffffd2b3),
  ),
  (
    icon: Icons.visibility_outlined,
    shade: Color(0xffa36950),
    light: Color(0xffffdac0),
  ),
  (
    icon: Icons.auto_awesome_outlined,
    shade: Color(0xff7b4376),
    light: Color(0xffffc9ed),
  ),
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
      final face = _faces[category.id.index];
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
              Color.lerp(face.shade, PillaraTokens.background, .26)!,
              face.shade,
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
