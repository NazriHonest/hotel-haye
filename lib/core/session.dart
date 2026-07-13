import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'secure_token_store.dart';

class SessionState {
  const SessionState({
    this.currentUser,
    this.isBusy = false,
    this.isRestoring = true,
  });

  final Map<String, dynamic>? currentUser;
  final bool isBusy;
  final bool isRestoring;

  bool get isAuthenticated => currentUser != null;
  bool get isPlatformAdmin => roleName == 'platform_admin';
  String get userName => currentUser?['full_name']?.toString() ?? 'User';
  String get roleName {
    final user = currentUser;
    if (user == null) return 'staff';
    if (user['is_superuser'] == true) return 'platform_admin';
    final hotelRole = user['hotel_role'];
    if (hotelRole is Map && hotelRole['name'] != null) {
      return hotelRole['name'].toString();
    }
    final role = user['role'];
    if (role is Map && role['name'] != null) return role['name'].toString();
    if (role is String) return role;
    return 'staff';
  }

  SessionState copyWith({
    Map<String, dynamic>? currentUser,
    bool clearUser = false,
    bool? isBusy,
    bool? isRestoring,
  }) {
    return SessionState(
      currentUser: clearUser ? null : currentUser ?? this.currentUser,
      isBusy: isBusy ?? this.isBusy,
      isRestoring: isRestoring ?? this.isRestoring,
    );
  }
}

class SessionController extends StateNotifier<SessionState> {
  SessionController({
    required ApiClient api,
    required SecureTokenStore tokenStore,
  }) : _api = api,
       _tokenStore = tokenStore,
       super(const SessionState()) {
    restoreSession();
  }

  final ApiClient _api;
  final SecureTokenStore _tokenStore;

  Future<void> restoreSession() async {
    final tokens = await _tokenStore.readTokens();
    if (tokens.accessToken == null || tokens.refreshToken == null) {
      state = state.copyWith(isRestoring: false, clearUser: true);
      return;
    }

    _api.setTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    try {
      final user = await _api.get('/auth/me') as Map<String, dynamic>;
      state = state.copyWith(currentUser: user, isRestoring: false);
    } catch (_) {
      await logout();
      state = state.copyWith(isRestoring: false);
    }
  }

  Future<void> login({
    required String baseUrl,
    required String usernameOrEmail,
    required String password,
  }) async {
    state = state.copyWith(isBusy: true);
    try {
      _api.updateBaseUrl(baseUrl);
      final tokens =
          await _api.post('/auth/login', {
                'username_or_email': usernameOrEmail,
                'password': password,
              })
              as Map<String, dynamic>;
      final accessToken = tokens['access_token']?.toString();
      final refreshToken = tokens['refresh_token']?.toString();
      if (accessToken == null || refreshToken == null) {
        throw ApiException(500, 'Login response did not include tokens');
      }

      _api.setTokens(accessToken: accessToken, refreshToken: refreshToken);
      await _tokenStore.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      final user = await _api.get('/auth/me') as Map<String, dynamic>;
      state = state.copyWith(currentUser: user);
    } finally {
      state = state.copyWith(isBusy: false, isRestoring: false);
    }
  }

  Future<void> changePassword(String currentPassword, String newPassword) {
    return _api.post('/auth/change-password', {
      'current_password': currentPassword,
      'new_password': newPassword,
    });
  }

  Future<void> logout() async {
    final token = _api.refreshToken;
    if (token != null) {
      try {
        await _api.post('/auth/logout', {'refresh_token': token});
      } catch (_) {
        // Local sign-out should still complete if the server token is expired.
      }
    }
    _api.setTokens();
    await _tokenStore.clear();
    state = state.copyWith(clearUser: true, isBusy: false);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    String? username,
    String? phone,
  }) {
    return _api.post('/auth/register', {
      'full_name': fullName,
      'email': email,
      'password': password,
      if (username != null && username.isNotEmpty) 'username': username,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
    });
  }
}
