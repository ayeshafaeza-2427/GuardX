import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../models/guardx_models.dart';

/// Global dark/light theme switcher (defaulting to Stitch deep midnight dark theme).
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.dark);

/// Tracks whether the user has dismissed onboarding for this session.
final hasSeenOnboardingProvider = StateProvider<bool>((ref) => false);

class AuthState {
  const AuthState({
    this.user,
    this.loading = false,
    this.restoring = false,
    this.guestMode = false,
    this.error,
  });

  final UserModel? user;
  final bool loading;
  final bool restoring;
  final bool guestMode;
  final String? error;

  bool get isAuthenticated => user != null;
}

class AuthController extends StateNotifier<AuthState> {
  AuthController(this._dio, this._store) : super(const AuthState());
  final Dio _dio;
  final SecureTokenStore _store;

  Future<bool> restoreSession() async {
    final token = await _store.getAccessToken();
    if (token == null || token.isEmpty) {
      return false;
    }
    state = const AuthState(restoring: true);
    try {
      final res = await _dio.get('/auth/me');
      final user = UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
      state = AuthState(user: user);
      return true;
    } catch (_) {
      await _store.clear();
      state = const AuthState();
      return false;
    }
  }

  void continueAsGuest() {
    state = const AuthState(guestMode: true);
  }

  void clearError() {
    if (state.error != null) {
      state = AuthState(
        user: state.user,
        loading: state.loading,
        guestMode: state.guestMode,
      );
    }
  }

  Future<bool> login(String email, String password) async {
    state = const AuthState(loading: true);
    try {
      final res = await _dio.post('/auth/login', data: {'email': email.trim(), 'password': password});
      await _store.saveTokens(
        access: res.data['access_token'] as String,
        refresh: res.data['refresh_token'] as String,
      );
      final user = UserModel.fromJson(Map<String, dynamic>.from(res.data['user'] as Map));
      state = AuthState(user: user);
      return true;
    } on DioException catch (e) {
      state = AuthState(error: formatApiError(e, fallback: 'Sign in failed. Please check your credentials.'));
      return false;
    } catch (_) {
      state = const AuthState(error: 'Unable to sign in right now. Please try again.');
      return false;
    }
  }

  Future<bool> register(String fullName, String email, String password) async {
    state = const AuthState(loading: true);
    try {
      final res = await _dio.post(
        '/auth/register',
        data: {'full_name': fullName.trim(), 'email': email.trim(), 'password': password},
      );
      await _store.saveTokens(
        access: res.data['access_token'] as String,
        refresh: res.data['refresh_token'] as String,
      );
      final user = UserModel.fromJson(Map<String, dynamic>.from(res.data['user'] as Map));
      state = AuthState(user: user);
      return true;
    } on DioException catch (e) {
      state = AuthState(error: formatApiError(e, fallback: 'Could not create your account. Please try again.'));
      return false;
    } catch (_) {
      state = const AuthState(error: 'Unable to create account right now. Please try again.');
      return false;
    }
  }

  Future<bool> updateProfile({
    String? fullName,
    String? phone,
    String? homeCity,
    String? safetyMode,
    String? preferredLanguage,
  }) async {
    if (state.user == null) return false;
    state = AuthState(user: state.user, loading: true);
    try {
      final res = await _dio.patch(
        '/users/me',
        data: {
          if (fullName != null) 'full_name': fullName.trim(),
          if (phone != null) 'phone': phone.trim(),
          if (homeCity != null) 'home_city': homeCity.trim(),
          if (safetyMode != null) 'safety_mode': safetyMode,
          if (preferredLanguage != null) 'preferred_language': preferredLanguage,
        },
      );
      final updated = UserModel.fromJson(Map<String, dynamic>.from(res.data as Map));
      state = AuthState(user: updated);
      return true;
    } on DioException catch (e) {
      state = AuthState(user: state.user, error: formatApiError(e, fallback: 'Could not update profile.'));
      return false;
    }
  }

  Future<bool> deleteAccount() async {
    state = AuthState(user: state.user, loading: true);
    try {
      await _dio.delete('/users/me');
      await _store.clear();
      state = const AuthState();
      return true;
    } on DioException catch (e) {
      state = AuthState(user: state.user, error: formatApiError(e, fallback: 'Could not delete account.'));
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {}
    await _store.clear();
    state = const AuthState();
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) => AuthController(ref.watch(apiClientProvider), ref.watch(tokenStoreProvider)),
);
