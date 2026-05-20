import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import 'api_service.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(apiServiceProvider));
});

sealed class AuthState { const AuthState(); }
class AuthInitial extends AuthState { const AuthInitial(); }
class AuthLoading extends AuthState { const AuthLoading(); }
class AuthAuthenticated extends AuthState {
  final User user;
  const AuthAuthenticated(this.user);
}
class AuthUnauthenticated extends AuthState { const AuthUnauthenticated(); }
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiService _api;

  AuthNotifier(this._api) : super(const AuthInitial()) {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedId = prefs.getInt('user_id');
    if (savedId == null) {
      state = const AuthUnauthenticated();
      return;
    }
    try {
      final user = await _api.getMe();
      state = AuthAuthenticated(user);
    } catch (_) {
      await prefs.remove('user_id');
      state = const AuthUnauthenticated();
    }
  }

  Future<void> login(String login, String password) async {
    state = const AuthLoading();
    try {
      final user = await _api.login(login, password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('user_id', user.id);
      state = AuthAuthenticated(user);
    } on ApiException catch (e) {
      state = AuthError(e.message);
    } catch (e) {
      state = AuthError(e.toString());
    }
  }

  Future<void> logout() async {
    try { await _api.logout(); } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    state = const AuthUnauthenticated();
  }

  Future<void> refreshUser() async {
    final s = state;
    if (s is AuthAuthenticated) {
      try {
        final user = await _api.getUser(s.user.id);
        state = AuthAuthenticated(user);
      } catch (_) {}
    }
  }

  Future<void> updateUser(int userId, Map<String, dynamic> data) async {
    final user = await _api.updateUser(userId, data);
    state = AuthAuthenticated(user);
  }
}
