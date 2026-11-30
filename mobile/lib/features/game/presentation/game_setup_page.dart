import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../catalog/domain/catalog.dart';
import '../domain/local_game.dart';
import 'game_frame.dart';

class GameSetupPage extends StatefulWidget {
  const GameSetupPage({
    required this.repository,
    required this.onBack,
    required this.onStart,
    this.categoryId,
    super.key,
  });

  final CatalogRepository repository;
  final VoidCallback onBack;
  final ValueChanged<LocalGame> onStart;
  final String? categoryId;

  @override
  State<GameSetupPage> createState() => _GameSetupPageState();
}

class _GameSetupPageState extends State<GameSetupPage> {
  late Future<List<GameCategory>> _catalog = widget.repository.loadCategories();
  final _first = TextEditingController();
  final _second = TextEditingController();
  var _online = false;
  var _starting = false;
  var _mode = GameMode.competitive;
  var _kind = QuestionKind.mixed;
  var _count = 10;
  CategoryId? _category;
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  Future<void> _start(CategoryId category) async {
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
      final questions = selectQuestions(catalog, _kind, _count);
      if (questions.length != _count) {
        setState(
          () => _error = 'Esta categoría no tiene suficientes preguntas. Cambia el tipo o la cantidad.',
        );
        return;
      }
      widget.onStart(
        LocalGame(
          first: first,
          second: second,
          mode: _mode,
          questions: questions,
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
    future: _catalog,
    builder: (context, snapshot) {
      final categories = snapshot.data ?? [];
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
              onPressed: _online || _starting || selected == null
                  ? null
                  : () => _start(selected.id),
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
            SegmentedButton<bool>(
              style: gameSegmentStyle,
              segments: const [
                ButtonSegment(value: false, label: Text('En este teléfono')),
                ButtonSegment(value: true, label: Text('En línea')),
              ],
              showSelectedIcon: false,
              selected: {_online},
              onSelectionChanged: _starting
                  ? null
                  : (choice) => setState(() {
                      _online = choice.single;
                      _error = null;
                    }),
            ),
            const SizedBox(height: 20),
            if (_online)
              const Text(
                'Podrán jugar en línea cuando esté disponible la vinculación de pareja.',
              )
            else if (snapshot.hasError)
              TextButton(
                onPressed: () => setState(
                  () => _catalog = widget.repository.loadCategories(),
                ),
                child: const Text(
                  'No pudimos cargar las categorías. Reintentar',
                ),
              )
            else if (!snapshot.hasData)
              const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando categorías',
                ),
              )
            else if (categories.isEmpty)
              const Text('Todavía no hay categorías disponibles.')
            else
              AbsorbPointer(
                absorbing: _starting,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Modo de juego',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _modeChoice(
                            GameMode.competitive,
                            Icons.emoji_events_outlined,
                            'Competitivo',
                            'Por puntos',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _modeChoice(
                            GameMode.casual,
                            Icons.sports_esports_outlined,
                            'Casual',
                            'Para conversar',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    DropdownButtonFormField<QuestionKind>(
                      initialValue: _kind,
                      isExpanded: true,
                      decoration: gameField('Tipo de preguntas'),
                      items: [
                        for (final kind in QuestionKind.values)
                          DropdownMenuItem(
                            value: kind,
                            child: Text(kind.label),
                          ),
                      ],
                      onChanged: (kind) => setState(() {
                        _kind = kind!;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<CategoryId>(
                      initialValue: selected!.id,
                      isExpanded: true,
                      decoration: gameField('Categoría'),
                      items: [
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category.id,
                            child: Text(category.title),
                          ),
                      ],
                      onChanged: (category) => setState(() {
                        _category = category;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Cantidad de rondas',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    SegmentedButton<int>(
                      style: gameSegmentStyle,
                      segments: [
                        for (final count in roundCounts)
                          ButtonSegment(value: count, label: Text('$count')),
                      ],
                      selected: {_count},
                      showSelectedIcon: false,
                      onSelectionChanged: (values) => setState(() {
                        _count = values.single;
                        _error = null;
                      }),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      '¿Quiénes juegan?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      controller: _first,
                      maxLength: 24,
                      decoration: gameField(
                        'Nombre del jugador 1',
                        hint: 'Jugador 1',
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
                      ).copyWith(counterText: ''),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );

  Widget _modeChoice(
    GameMode mode,
    IconData icon,
    String title,
    String subtitle,
  ) => Semantics(
    selected: _mode == mode,
    child: GlassCard(
      radius: 16,
      gradient: _mode == mode
          ? const LinearGradient(
              colors: [PillaraTokens.elevated, Color(0xff522d42)],
            )
          : null,
      child: TextButton(
        onPressed: () => setState(() => _mode = mode),
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        ),
        child: Column(
          children: [
            Icon(icon, size: 25),
            const SizedBox(height: 5),
            Text(title, textAlign: TextAlign.center),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: PillaraTokens.muted),
            ),
          ],
        ),
      ),
    ),
  );
}
