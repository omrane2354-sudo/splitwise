import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/api_client.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated }

class AuthState extends Equatable {
  final AuthStatus status;
  final UserModel? user;
  final String? error;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    String? error,
  }) =>
      AuthState(
        status: status ?? this.status,
        user: user ?? this.user,
        error: error,
      );

  @override
  List<Object?> get props => [status, user, error];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._api) : super(const AuthState());

  final ApiClient _api;
  static const _tokenKey = 'splitflow_jwt';

  Future<void> restoreSession() async {
    emit(state.copyWith(status: AuthStatus.loading, error: null));
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_tokenKey);
      if (saved == null || saved.isEmpty) {
        emit(const AuthState(status: AuthStatus.unauthenticated));
        return;
      }
      _api.setToken(saved);
      final me = await _api.get('/api/auth/me') as Map<String, dynamic>;
      emit(AuthState(
        status: AuthStatus.authenticated,
        user: UserModel.fromJson(me),
      ));
    } catch (_) {
      _api.setToken(null);
      emit(const AuthState(status: AuthStatus.unauthenticated));
    }
  }

  Future<void> login(String email, String password) async {
    emit(state.copyWith(status: AuthStatus.loading, error: null));
    try {
      final data = await _api.post('/api/auth/login', {
        'email': email.trim(),
        'password': password,
      }) as Map<String, dynamic>;
      await _persistAuth(data);
    } catch (e) {
      emit(AuthState(status: AuthStatus.unauthenticated, error: e.toString()));
    }
  }

  Future<void> signup(String name, String email, String password) async {
    emit(state.copyWith(status: AuthStatus.loading, error: null));
    try {
      final data = await _api.post('/api/auth/signup', {
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      }) as Map<String, dynamic>;
      await _persistAuth(data);
    } catch (e) {
      emit(AuthState(status: AuthStatus.unauthenticated, error: e.toString()));
    }
  }

  Future<void> _persistAuth(Map<String, dynamic> data) async {
    final token = data['access_token'] as String;
    final user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
    _api.setToken(token);
    emit(AuthState(status: AuthStatus.authenticated, user: user));
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _api.setToken(null);
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }
}
