import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'app_config.dart';
import 'secure_token_store.dart';
import 'session.dart';

final httpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final tokenStoreProvider = Provider<SecureTokenStore>((ref) {
  return SecureTokenStore(const FlutterSecureStorage());
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStore = ref.watch(tokenStoreProvider);
  return ApiClient(
    baseUrl: AppConfig.apiBaseUrl,
    client: ref.watch(httpClientProvider),
    onTokensChanged: tokenStore.saveTokens,
    onTokensCleared: tokenStore.clear,
  );
});

final sessionControllerProvider =
    StateNotifierProvider<SessionController, SessionState>((ref) {
      return SessionController(
        api: ref.watch(apiClientProvider),
        tokenStore: ref.watch(tokenStoreProvider),
      );
    });

final adminLoginVisibleProvider = StateProvider<bool>((ref) => false);
