import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/for_you/for_you_screen.dart';
import '../features/franchise/franchise_screen.dart';
import '../features/franchise/franchises_screen.dart';
import '../features/home/home_screen.dart';
import '../features/library/library_screen.dart';
import '../features/licences/licences_screen.dart';
import '../features/onboarding/sign_in_screen.dart';
import '../features/onboarding/sign_up_screen.dart';
import '../features/onboarding/splash_screen.dart';
import '../features/onboarding/taste_screen.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/person/person_screen.dart';
import '../features/search/search_screen.dart';
import '../features/shell/app_shell.dart';
import '../features/sync/import_screen.dart';
import '../features/sync/sync_screen.dart';
import '../features/title/title_screen.dart';
import '../state/core_providers.dart';
import '../state/settings_notifier.dart';

const _signedOutRoutes = {'/welcome', '/sign-up', '/sign-in'};

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref
    ..listen(authStateProvider, (_, _) => refresh.value++)
    ..listen(
      settingsProvider.select((s) => (s.loaded, s.tasteDone)),
      (_, _) => refresh.value++,
    )
    ..onDispose(refresh.dispose);

  String? redirect(BuildContext context, GoRouterState state) {
    final location = state.matchedLocation;
    final auth = ref.read(authStateProvider);
    if (!auth.hasValue) return location == '/splash' ? null : '/splash';
    final user = auth.value;
    if (user == null) {
      return _signedOutRoutes.contains(location) ? null : '/welcome';
    }
    final settings = ref.read(settingsProvider);
    if (!settings.loaded) return location == '/splash' ? null : '/splash';
    if (!settings.tasteDone) return location == '/taste' ? null : '/taste';
    if (_signedOutRoutes.contains(location) ||
        location == '/taste' ||
        location == '/splash') {
      return '/home';
    }
    return null;
  }

  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: redirect,
    routes: [
      GoRoute(path: '/splash', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/sign-up', builder: (_, _) => const SignUpScreen()),
      GoRoute(path: '/sign-in', builder: (_, _) => const SignInScreen()),
      GoRoute(path: '/taste', builder: (_, _) => const TasteScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: (_, _) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/search', builder: (_, _) => const SearchScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/for-you', builder: (_, _) => const ForYouScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/library',
                builder: (_, _) => const LibraryScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/title/:id',
        builder: (_, state) => TitleScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/franchises', builder: (_, _) => const FranchisesScreen()),
      GoRoute(
        path: '/person/:id',
        builder: (_, state) =>
            PersonScreen(id: int.tryParse(state.pathParameters['id']!) ?? 0),
      ),
      GoRoute(
        path: '/franchise/:id',
        builder: (_, state) =>
            FranchiseScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(path: '/sync', builder: (_, _) => const SyncScreen()),
      GoRoute(path: '/import', builder: (_, _) => const ImportScreen()),
      GoRoute(path: '/licences', builder: (_, _) => const LicencesScreen()),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
