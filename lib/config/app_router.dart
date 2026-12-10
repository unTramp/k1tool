import 'package:go_router/go_router.dart';
import 'package:wallet/coin/coin_page.dart';
import 'package:wallet/login/login_page.dart';
import 'package:wallet/pool/pool_page.dart';
import 'package:wallet/portfolio/portfolio_page.dart';
import 'package:wallet/settings/settings_page.dart';
import 'package:wallet/widgets/app_shell.dart';
import 'package:wallet/workers/workers_page.dart';

GoRouter createRouter(String initialLocation) => GoRouter(
      initialLocation: initialLocation,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              AppShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => const PortfolioPage(),
                routes: [
                  GoRoute(
                    path: 'coin/:pool',
                    builder: (context, state) => CoinPage(
                      poolId: state.pathParameters['pool']!,
                      initialTab: state.uri.queryParameters['tab'],
                    ),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/workers',
                builder: (context, state) => const WorkersPage(),
                routes: [
                  // Coin in the «Аппараты» (Devices) tab: "back" goes to the list.
                  GoRoute(
                    path: 'coin/:pool',
                    builder: (context, state) => CoinPage(
                      poolId: state.pathParameters['pool']!,
                      initialTab: state.uri.queryParameters['tab'],
                    ),
                  ),
                ],
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/pool',
                builder: (context, state) => const PoolPage(),
              ),
            ]),
            StatefulShellBranch(routes: [
              GoRoute(
                path: '/settings',
                builder: (context, state) => const SettingsPage(),
              ),
            ]),
          ],
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginPage(),
        ),
      ],
    );
