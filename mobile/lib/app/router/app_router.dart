import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/catalog/domain/catalog.dart';
import '../../features/catalog/presentation/categories_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/game/domain/local_game.dart';
import '../../features/game/presentation/game_results_page.dart';
import '../../features/game/presentation/game_setup_page.dart';
import '../../features/game/presentation/local_game_page.dart';
import '../../shared/widgets/design_widgets.dart';
import '../../shared/widgets/floating_tab_bar.dart';

GoRouter buildRouter(CatalogRepository catalog) => GoRouter(
  initialLocation: '/home',
  routes: [
    ShellRoute(
      builder: (context, state, child) => _AppShell(
        active: state.uri.path == '/home'
            ? PillaraTab.home
            : PillaraTab.categories,
        child: child,
      ),
      routes: [
        GoRoute(
          path: '/home',
          name: 'home',
          pageBuilder: (context, state) => NoTransitionPage(
            key: state.pageKey,
            child: HomePage(
              onPlay: () => context.goNamed('game-setup'),
              onLink: () => _showFeatureStatus(context, PillaraTab.couple),
            ),
          ),
        ),
        GoRoute(
          path: '/explore',
          name: 'categories',
          pageBuilder: (context, state) => NoTransitionPage(
            key: state.pageKey,
            child: CategoriesPage(
              repository: catalog,
              onBack: () => context.goNamed('home'),
              onPlay: (category) => context.goNamed(
                'game-setup',
                queryParameters: {'category': category.name},
              ),
            ),
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/game/setup',
      name: 'game-setup',
      builder: (context, state) {
        final category = state.uri.queryParameters['category'];
        return GameSetupPage(
          repository: catalog,
          categoryId: category,
          onBack: () =>
              context.goNamed(category == null ? 'home' : 'categories'),
          onStart: (game) => context.goNamed('game-local', extra: game),
        );
      },
    ),
    GoRoute(
      path: '/game/local',
      name: 'game-local',
      redirect: (context, state) =>
          state.extra is LocalGame ? null : '/game/setup',
      onExit: (context, state) => _confirmExit(context, state.extra),
      builder: (context, state) {
        final game = state.extra as LocalGame;
        return LocalGamePage(
          game: game,
          onExit: () => context.goNamed('home'),
          onFinish: () => context.goNamed('game-results', extra: game),
        );
      },
    ),
    GoRoute(
      path: '/game/results',
      name: 'game-results',
      redirect: (context, state) => switch (state.extra) {
        LocalGame(stage: TurnStage.completed) => null,
        _ => '/game/setup',
      },
      builder: (context, state) {
        final game = state.extra as LocalGame;
        return GameResultsPage(
          game: game,
          onExit: () => context.goNamed('home'),
          onRematch: () => context.goNamed('game-local', extra: game.rematch()),
        );
      },
    ),
  ],
);

Future<bool> _confirmExit(BuildContext context, Object? extra) async {
  if (extra is! LocalGame || !extra.active) return true;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('¿Abandonar la partida?'),
      content: const Text('Se perderá el progreso de esta partida.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Seguir jugando'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Abandonar'),
        ),
      ],
    ),
  );
  if (confirmed == true) extra.abandon();
  return confirmed == true;
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.active, required this.child});

  final PillaraTab active;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AmbientBackground(
        child: SafeArea(
          minimum: const EdgeInsets.only(top: 24, bottom: 14),
          child: Column(
            children: [
              Expanded(child: child),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: FloatingTabBar(
                  active: active,
                  onSelect: (tab) {
                    switch (tab) {
                      case PillaraTab.home:
                        context.goNamed('home');
                      case PillaraTab.categories:
                        context.goNamed('categories');
                      case PillaraTab.statistics:
                      case PillaraTab.couple:
                        _showFeatureStatus(context, tab);
                    }
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

void _showFeatureStatus(BuildContext context, PillaraTab tab) {
  final message = switch (tab) {
    PillaraTab.statistics =>
      'Aquí podrás consultar el historial y los resultados de sus partidas.',
    PillaraTab.couple =>
      'Podrás vincular a tu pareja cuando esté disponible el modo en línea.',
    _ => throw ArgumentError.value(tab),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
    );
}
