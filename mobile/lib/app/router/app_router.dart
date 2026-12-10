import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../features/catalog/domain/catalog.dart';
import '../../features/game/data/local_game_history.dart';
import '../../features/game/domain/local_game.dart';
import '../../features/game/presentation/game_results_page.dart';
import '../../features/game/presentation/game_setup_page.dart';
import '../../features/game/presentation/local_game_page.dart';
import '../../features/game/presentation/local_statistics_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/online/data/online.dart';
import '../../features/online/presentation/account_page.dart';
import '../../features/online/presentation/online_game_page.dart';
import '../../features/online/presentation/online_pair_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../shared/widgets/design_widgets.dart';

typedef _FinishedGame = ({LocalGame game, Future<bool> saved});

GoRouter buildRouter(CatalogRepository catalog) {
  const history = LocalGameHistory();
  final online = OnlineRepository();
  return GoRouter(
    initialLocation: '/home',
    routes: [
      GoRoute(
        path: '/home',
        name: 'home',
        builder: (context, state) => HomePage(
          onPlay: () => context.goNamed('game-setup'),
          onProfile: () => context.pushNamed('couple'),
          onStatistics: () => context.pushNamed('statistics'),
          onSettings: () => context.pushNamed('settings'),
          onLogout: () async {
            try {
              await online.logout();
            } catch (_) {
              // La sesión local se limpia igual dentro de logout().
            }
          },
        ),
      ),
      GoRoute(
        path: '/ranking',
        name: 'statistics',
        builder: (context, state) => _PageChrome(
          child: LocalStatisticsPage(
            history: history,
            online: online,
            showHistory: state.uri.queryParameters['view'] == 'history',
            onOnlineGame: (id) => context.pushNamed(
              'game-remote',
              pathParameters: {'id': id},
              queryParameters: {'from': 'statistics'},
            ),
            onPlay: () => context.goNamed('game-setup'),
            onBack: () => _goBack(context),
          ),
        ),
      ),
      GoRoute(
        path: '/couple',
        name: 'couple',
        builder: (context, state) => _PageChrome(
          child: OnlinePairPage(
            repository: online,
            onLogin: () => context.go('/auth/login'),
            onRegister: () => context.go('/auth/register'),
            onGame: (id) =>
                context.goNamed('game-remote', pathParameters: {'id': id}),
            onPlay: () =>
                context.goNamed('game-setup', queryParameters: {'online': '1'}),
            onHistory: () => context.goNamed(
              'statistics',
              queryParameters: {'view': 'history'},
            ),
            onBack: () => _goBack(context),
          ),
        ),
      ),
      GoRoute(
        path: '/settings',
        name: 'settings',
        builder: (context, state) => SettingsPage(
          onBack: () => context.pop(),
          onCouple: () => context.goNamed('couple'),
        ),
      ),
      GoRoute(
        path: '/auth/:action',
        redirect: (context, state) =>
            ['login', 'register'].contains(state.pathParameters['action'])
            ? null
            : '/couple',
        builder: (context, state) => AccountPage(
          repository: online,
          register: state.pathParameters['action'] == 'register',
          onBack: () => context.goNamed('couple'),
          onSuccess: () => context.goNamed('couple'),
        ),
      ),
      GoRoute(
        path: '/statistics/remote',
        redirect: (context, state) => '/ranking?view=history',
      ),
      GoRoute(
        path: '/game/remote/:id',
        name: 'game-remote',
        builder: (context, state) => OnlineGamePage(
          key: ValueKey(state.pathParameters['id']),
          repository: online,
          id: state.pathParameters['id']!,
          onBack: () {
            if (state.uri.queryParameters['from'] != 'statistics') {
              context.goNamed('couple');
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.goNamed(
                'statistics',
                queryParameters: {'view': 'history'},
              );
            }
          },
          onStatistics: () => context.goNamed(
            'statistics',
            queryParameters: {'view': 'history'},
          ),
          onRematch: (id) =>
              context.goNamed('game-remote', pathParameters: {'id': id}),
          onRoulette: (kind) => context.goNamed(
            'game-setup',
            queryParameters: {'online': '1', 'roulette': '1', 'kind': kind},
          ),
        ),
      ),
      GoRoute(
        path: '/game/setup',
        name: 'game-setup',
        builder: (context, state) {
          final category = state.uri.queryParameters['category'];
          final step = int.tryParse(state.uri.queryParameters['step'] ?? '');
          return GameSetupPage(
            repository: catalog,
            categoryId: category,
            initialStep: step ?? 0,
            online: online,
            startOnline: state.uri.queryParameters['online'] == '1',
            startRoulette: state.uri.queryParameters['roulette'] == '1',
            onPair: () => context.goNamed('couple'),
            onRemote: (game) =>
                context.goNamed('game-remote', pathParameters: {'id': game.id}),
            onBack: () => context.goNamed(
              state.uri.queryParameters['online'] == '1' ? 'couple' : 'home',
            ),
            onStart: (game) => context.goNamed('game-local', extra: game),
          );
        },
      ),
      GoRoute(
        path: '/game/local',
        name: 'game-local',
        redirect: (context, state) => switch (state.extra) {
          LocalGame(active: true) => null,
          _ => '/game/setup',
        },
        onExit: (context, state) => _confirmExit(context, state.extra),
        builder: (context, state) {
          final game = state.extra as LocalGame;
          return LocalGamePage(
            game: game,
            onExit: () => context.goNamed('home'),
            onFinish: () => context.goNamed(
              'game-results',
              extra: (game: game, saved: history.remember(game)),
            ),
          );
        },
      ),
      GoRoute(
        path: '/game/results',
        name: 'game-results',
        redirect: (context, state) => switch (state.extra) {
          _FinishedGame() => null,
          _ => '/game/setup',
        },
        builder: (context, state) {
          final finished = state.extra as _FinishedGame;
          final game = finished.game;
          return GameResultsPage(
            game: game,
            saved: finished.saved,
            onExit: () => context.goNamed('home'),
            onStatistics: () => context.goNamed(
              'statistics',
              queryParameters: {'view': 'history'},
            ),
            onRematch: () =>
                context.goNamed('game-setup', queryParameters: {'step': '2'}),
          );
        },
      ),
    ],
  );
}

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

class _PageChrome extends StatelessWidget {
  const _PageChrome({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: AmbientBackground(
        child: SafeArea(
          minimum: const EdgeInsets.only(top: 24, bottom: 14),
          child: child,
        ),
      ),
    ),
  );
}

void _goBack(BuildContext context) =>
    context.canPop() ? context.pop() : context.goNamed('home');
