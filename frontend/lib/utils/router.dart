import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/signup_screen.dart';
import '../screens/posts/posts_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/shell/app_shell.dart';
import '../screens/trainees/trainee_posts_screen.dart';
import '../screens/trainees/trainees_screen.dart';
import '../services/auth_service.dart';

class _AuthNotifierListener extends ChangeNotifier {
  _AuthNotifierListener(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
  final Ref _ref;
}

Page<void> _noTransition(Widget child) =>
    NoTransitionPage<void>(child: child);

final routerProvider = Provider<GoRouter>((ref) {
  final listener = _AuthNotifierListener(ref);

  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: listener,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final isAuth = authState is AuthAuthenticated;
      final isLoading = authState is AuthInitial || authState is AuthLoading;
      final isAuthRoute = state.matchedLocation == '/login' || state.matchedLocation == '/signup';

      if (isLoading) return null;
      if (!isAuth && !isAuthRoute) return '/login';
      if (isAuth && isAuthRoute) {
        final user = (authState as AuthAuthenticated).user;
        return user.isTrainer ? '/trainees' : '/posts';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        pageBuilder: (_, __) => _noTransition(const LoginScreen()),
      ),
      GoRoute(
        path: '/signup',
        pageBuilder: (_, __) => _noTransition(const SignupScreen()),
      ),
      ShellRoute(
        builder: (_, __, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: '/posts',
            pageBuilder: (_, __) => _noTransition(const PostsScreen()),
          ),
          GoRoute(
            path: '/trainees',
            pageBuilder: (_, __) => _noTransition(const TraineesScreen()),
          ),
          GoRoute(
            path: '/trainees/:id/posts',
            pageBuilder: (_, state) {
              final id = int.parse(state.pathParameters['id']!);
              final extra = state.extra as Map<String, dynamic>?;
              return _noTransition(TraineePostsScreen(
                traineeId: id,
                traineeName: extra?['name'] as String? ?? '',
                traineeLogin: extra?['login'] as String? ?? '',
                traineeWeight: extra?['weight'] as int?,
                traineeHeight: extra?['height'] as int?,
                traineeAge: extra?['age'] as int?,
              ));
            },
          ),
          GoRoute(
            path: '/profile',
            pageBuilder: (_, __) => _noTransition(const ProfileScreen()),
          ),
        ],
      ),
    ],
  );

  ref.onDispose(listener.dispose);

  return router;
});
