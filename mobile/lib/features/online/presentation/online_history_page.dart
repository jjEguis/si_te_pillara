import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../game/presentation/game_frame.dart';
import '../data/online.dart';

class OnlineHistoryPage extends StatefulWidget {
  const OnlineHistoryPage({
    required this.repository,
    required this.onBack,
    required this.onGame,
    super.key,
  });
  final OnlineRepository repository;
  final VoidCallback onBack;
  final ValueChanged<String> onGame;

  @override
  State<OnlineHistoryPage> createState() => _OnlineHistoryPageState();
}

class _OnlineHistoryPageState extends State<OnlineHistoryPage> {
  late var _stats = widget.repository.statistics();
  final _games = <OnlineGame>[];
  String? _next, _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    // Start this only after FutureBuilder has attached its listener.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await widget.repository.list(history: true, cursor: _next);
      if (mounted) {
        setState(() {
          _games.addAll(page.games);
          _next = page.next;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is OnlineError
              ? e.message
              : 'No pudimos cargar el historial.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => GameFrame(
    title: 'Estadísticas en línea',
    onBack: widget.onBack,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FutureBuilder(
          future: _stats,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () {
                  final stats = widget.repository.statistics();
                  setState(() {
                    _stats = stats;
                  });
                },
                child: const Text('Volver a consultar estadísticas'),
              );
            }
            final stats = snapshot.data;
            if (stats == null) {
              return const Center(
                child: CircularProgressIndicator(
                  semanticsLabel: 'Cargando estadísticas',
                ),
              );
            }
            return GlassCard(
              radius: PillaraTokens.of(context).cardRadius,
              elevated: true,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${stats.matches} partidas',
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(fontSize: 30),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${stats.wins} victorias · ${stats.losses} derrotas · ${stats.ties} empates',
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 18),
        Text('Historial', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        if (_games.isEmpty && !_loading && _error == null)
          const Text('Aún no hay partidas en línea terminadas.'),
        for (final entry in _games)
          Padding(
            key: ValueKey(entry.id),
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              radius: PillaraTokens.of(context).cardRadius,
              gradient: PillaraTokens.optionGlass,
              child: Material(
                type: MaterialType.transparency,
                child: ListTile(
                  title: Text(entry.title),
                  subtitle: Text('${entry.count} rondas'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => widget.onGame(entry.id),
                ),
              ),
            ),
          ),
        if (_error case final String error) Text(error),
        if (_loading)
          const Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Cargando historial',
            ),
          )
        else if (_next != null || _error != null)
          TextButton(
            onPressed: _load,
            child: Text(_error == null ? 'Ver más partidas' : 'Reintentar'),
          ),
      ],
    ),
  );
}
