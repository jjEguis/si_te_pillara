import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/sliding_segments.dart';
import '../../catalog/domain/catalog.dart';
import '../../online/data/online.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';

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
    this.initialKind,
    this.categoryId,
    super.key,
  });

  final CatalogRepository repository;
  final VoidCallback onBack;
  final ValueChanged<LocalGame> onStart;
  final String? categoryId, initialKind;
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
  late var _roulette = widget.startRoulette;
  final _wheelKey = GlobalKey<_CategoryWheelState>();
  String? _landed;

  Future<List<GameCategory>> _categories() async {
    if (!_online) return _catalog;
    final remote = await widget.online.categories(_kind);
    return [
      for (final category in remote)
        GameCategory(
          id: category.id,
          title: category.title,
          description: '',
          filters: const {},
        ),
    ];
  }

  Future<List<GameCategory>>? _shownCatalog;

  void _refreshCatalog() {
    _shownCatalog = _categories();
  }

  late var _kind =
      QuestionKind.values
          .where((kind) => kind.name == widget.initialKind)
          .firstOrNull ??
      QuestionKind.mixed;
  CategoryId? _category;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _start(
    GameCategory selected,
    List<GameCategory> categories,
  ) async {
    final category = selected.id;
    if (_online) {
      setState(() {
        _starting = true;
        _error = null;
        _landed = null;
      });
      final roulette = _roulette;
      final config = '${roulette ? 'roulette' : category.name}/${_kind.name}';
      final key = _createKeys.putIfAbsent(config, commandKey);
      try {
        final game = await widget.online.create(
          roulette ? null : category,
          _kind,
          key,
        );
        if (!mounted) return;
        if (roulette) {
          final target = categories.indexWhere(
            (item) => item.title == game.title,
          );
          if (target >= 0) await _wheelKey.currentState?.spinTo(target);
          if (!mounted) return;
          setState(() => _landed = game.title);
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
        if (mounted) setState(() => _starting = false);
      }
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
      final questions = selectQuestions(catalog, _kind, roundCount);
      if (questions.length != roundCount) {
        setState(
          () => _error = 'Esta categoría no tiene suficientes preguntas. Cambia el tipo de pregunta.',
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
  Widget build(BuildContext context) => FutureBuilder<List<GameCategory>>(
    future: _shownCatalog ??= _categories(),
    builder: (context, snapshot) {
      final categories = snapshot.connectionState == ConnectionState.done
          ? snapshot.data ?? <GameCategory>[]
          : <GameCategory>[];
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
              label: _starting
                  ? (_online && _roulette ? 'Girando…' : 'Cargando preguntas…')
                  : (_online && _roulette ? 'Girar ruleta' : 'Comenzar'),
              icon: Icons.arrow_forward_rounded,
              primary: true,
              onPressed: _starting || selected == null
                  ? null
                  : () => _start(selected, categories),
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
            DropdownButtonFormField<QuestionKind>(
              initialValue: _kind,
              isExpanded: true,
              decoration: gameField(
                'Tipo de preguntas',
                icon: Icons.layers_outlined,
              ),
              items: [
                for (final kind in QuestionKind.values)
                  DropdownMenuItem(value: kind, child: Text(kind.label)),
              ],
              onChanged: _starting
                  ? null
                  : (kind) => setState(() {
                      _kind = kind!;
                      _error = null;
                      if (_online) _refreshCatalog();
                    }),
            ),
            const SizedBox(height: 16),
            if (snapshot.hasError)
              TextButton(
                onPressed: () => setState(() {
                  if (!_online) _catalog = widget.repository.loadCategories();
                  _refreshCatalog();
                }),
                child: const Text(
                  'No pudimos cargar las categorías. Reintentar',
                ),
              )
            else if (snapshot.connectionState != ConnectionState.done)
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando categorías',
                ),
              )
            else if (categories.isEmpty)
              const Text(
                'No hay categorías con suficientes preguntas de este tipo.',
              )
            else
              AbsorbPointer(
                absorbing: _starting,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_online) ...[
                      SlidingSegments<bool>(
                        options: const [
                          (value: false, label: 'Elegir categoría'),
                          (value: true, label: 'Ruleta'),
                        ],
                        selected: _roulette,
                        onSelect: _starting
                            ? null
                            : (roulette) => setState(() {
                                _roulette = roulette;
                                _error = null;
                                _landed = null;
                              }),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (_online && _roulette) ...[
                      _CategoryWheel(key: _wheelKey, categories: categories),
                      const SizedBox(height: 10),
                      if (_landed case final String title)
                        Semantics(
                          liveRegion: true,
                          child: Text(title, textAlign: TextAlign.center),
                        )
                      else
                        Text(
                          categories
                              .map((category) => category.title)
                              .join(' · '),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: PillaraTokens.muted),
                        ),
                    ] else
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
}

class _CategoryWheel extends StatefulWidget {
  const _CategoryWheel({required super.key, required this.categories});

  final List<GameCategory> categories;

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
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Center(
      child: SizedBox.square(
        dimension: 200,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned.fill(
              top: 8,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) =>
                    Transform.rotate(angle: _rotation, child: child),
                child: CustomPaint(painter: _WheelPainter(widget.categories)),
              ),
            ),
            const Icon(
              Icons.arrow_drop_down_rounded,
              color: PillaraTokens.peach,
              size: 38,
            ),
            Center(
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: PillaraTokens.pink,
                  border: Border.all(color: PillaraTokens.ink, width: 1.5),
                  boxShadow: const [
                    BoxShadow(color: Color(0x88e9a9c7), blurRadius: 14),
                  ],
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  size: 19,
                  color: PillaraTokens.background,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.categories);

  final List<GameCategory> categories;

  static const _colors = [
    Color(0xff8a4a63),
    Color(0xff6b4a8f),
    Color(0xffa05a3f),
    Color(0xff4d4a8f),
    Color(0xff8f4a6e),
    Color(0xff5a3f7a),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 2;
    final disk = Rect.fromCircle(center: center, radius: radius);
    final angle = 2 * math.pi / categories.length;
    for (final (index, category) in categories.indexed) {
      final middle = -math.pi / 2 + index * angle;
      canvas.drawArc(
        disk,
        middle - angle / 2,
        angle,
        true,
        Paint()..color = _colors[category.id.index],
      );
      canvas.drawArc(
        disk,
        middle - angle / 2,
        angle,
        true,
        Paint()
          ..color = PillaraTokens.border
          ..style = PaintingStyle.stroke,
      );
      final text = TextPainter(
        text: TextSpan(
          text: switch (category.id) {
            CategoryId.history => 'Historia',
            CategoryId.knowledge => 'Conocerse',
            CategoryId.trick => 'Trampa',
            CategoryId.future => 'Futuro',
            CategoryId.unfiltered => 'Sin filtros',
            CategoryId.connection => 'Conexión',
          },
          style: const TextStyle(
            color: PillaraTokens.ink,
            fontFamily: 'Manrope',
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final position =
          center + Offset(math.cos(middle), math.sin(middle)) * (radius * .65);
      text.paint(canvas, position - Offset(text.width / 2, text.height / 2));
      text.dispose();
    }
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x008d578e), Color(0x00eda6cc), Color(0x66eda6cc)],
          stops: [.4, .78, 1],
        ).createShader(disk),
    );
    canvas.drawCircle(
      center,
      radius - .5,
      Paint()
        ..color = PillaraTokens.glassEdge
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) =>
      oldDelegate.categories != categories;
}
