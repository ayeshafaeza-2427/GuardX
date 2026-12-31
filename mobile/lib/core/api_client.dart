import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Default API base URL:
/// - Android emulator: http://10.0.2.2:8000/api/v1
/// - Physical Android phone (same Wi-Fi): --dart-define=GUARDX_API_URL=http://<PC-LAN-IP>:8000/api/v1
/// - Production: --dart-define=GUARDX_API_URL=https://api.example.com/api/v1
const String kGuardXApiBaseUrl = String.fromEnvironment(
  'GUARDX_API_URL',
  defaultValue: 'http://10.0.2.2:8000/api/v1',
);

/// Converts DioException failures into clear, actionable user-facing messages
/// without hiding unreachable backend errors.
String formatApiError(DioException e, {String fallback = 'Request failed'}) {
  final serverMsg = e.response?.data is Map
      ? ((e.response?.data['error'] is Map
              ? e.response?.data['error']['message']
              : e.response?.data['detail'])
          ?.toString())
      : null;
  if (serverMsg != null && serverMsg.trim().isNotEmpty) {
    return serverMsg.trim();
  }

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
      return 'Could not connect to GuardX server at $kGuardXApiBaseUrl (timed out). '
          'Ensure the backend is running with --host 0.0.0.0 --port 8000, '
          'your phone and PC share the same Wi-Fi, and Windows Firewall allows port 8000.';
    case DioExceptionType.connectionError:
      return 'Cannot reach GuardX server at $kGuardXApiBaseUrl. '
          'Check that the backend is running, Wi-Fi is connected, and the API IP matches your PC.';
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
      return 'Server at $kGuardXApiBaseUrl took too long to respond. Please try again.';
    case DioExceptionType.badCertificate:
      return 'Secure connection (TLS) to $kGuardXApiBaseUrl failed. Check server certificate.';
    case DioExceptionType.badResponse:
      final code = e.response?.statusCode;
      return code != null ? 'Server returned an error (HTTP $code).' : fallback;
    default:
      return e.message ?? fallback;
  }
}

const _kAccessTokenKey = 'guardx_access_token';
const _kRefreshTokenKey = 'guardx_refresh_token';

class SecureTokenStore {
  SecureTokenStore(this._storage);
  final FlutterSecureStorage _storage;

  Future<String?> getAccessToken() => _storage.read(key: _kAccessTokenKey);
  Future<String?> getRefreshToken() => _storage.read(key: _kRefreshTokenKey);

  Future<void> saveTokens({required String access, required String refresh}) async {
    await _storage.write(key: _kAccessTokenKey, value: access);
    await _storage.write(key: _kRefreshTokenKey, value: refresh);
  }

  Future<void> clear() async {
    await _storage.delete(key: _kAccessTokenKey);
    await _storage.delete(key: _kRefreshTokenKey);
  }
}

final tokenStoreProvider = Provider<SecureTokenStore>(
  (ref) => SecureTokenStore(const FlutterSecureStorage()),
);

final apiClientProvider = Provider<Dio>((ref) {
  final store = ref.watch(tokenStoreProvider);
  final dio = Dio(
    BaseOptions(
      baseUrl: kGuardXApiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {'Content-Type': 'application/json'},
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await store.getAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (err, handler) async {
        // Attempt single silent refresh on 401
        if (err.response?.statusCode == 401 && err.requestOptions.extra['_retried'] != true) {
          final refresh = await store.getRefreshToken();
          if (refresh != null && refresh.isNotEmpty) {
            try {
              final r = await Dio(BaseOptions(baseUrl: kGuardXApiBaseUrl)).post(
                '/auth/refresh',
                data: {'refresh_token': refresh},
              );
              final nextAccess = r.data['access_token'] as String;
              final nextRefresh = r.data['refresh_token'] as String;
              await store.saveTokens(access: nextAccess, refresh: nextRefresh);
              err.requestOptions.headers['Authorization'] = 'Bearer $nextAccess';
              err.requestOptions.extra['_retried'] = true;
              final retried = await dio.fetch(err.requestOptions);
              return handler.resolve(retried);
            } catch (_) {
              await store.clear();
            }
          }
        }
        handler.next(err);
      },
    ),
  );

  return dio;
});
