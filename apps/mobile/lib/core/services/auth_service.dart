// ignore_for_file: prefer_initializing_formals

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../config/api_config.dart';
import '../models/auth_models.dart';
import '../models/user.dart';
import 'api_service.dart';
import 'api_warmup.dart';
import 'storage_service.dart';

part 'auth_service.g.dart';

class AuthService {
  const AuthService({
    required ApiService apiService,
    required StorageService storageService,
  }) : _apiService = apiService,
       _storageService = storageService;

  final ApiService _apiService;
  final StorageService _storageService;

  /// Requests an OTP for [phone].
  ///
  /// Deliberately a single attempt: a timed-out retry could trigger a second
  /// SMS (and burn the per-phone send limit) because the first request may have
  /// already dispatched the code server-side. The server responds before the
  /// SMS round-trip, so a successful send returns quickly.
  Future<OtpChallenge> sendOtp(String phone) async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/auth/send-otp',
        data: {'phone': phone},
      );
      return OtpChallenge.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<VerifyOtpResult> verifyOtp({
    required String otpSessionId,
    required String otp,
  }) async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/auth/verify-otp',
        data: {'otp_session_id': otpSessionId, 'otp': otp},
      );
      final result = VerifyOtpResult.fromJson(response.data!);
      await _storageService.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );
      return result;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<User> me() async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/user/me',
      );
      return User.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<User> updateMe({String? name, String? email, String? city}) async {
    try {
      final data = <String, dynamic>{};
      if (name != null) {
        data['name'] = name;
      }
      if (email != null) {
        data['email'] = email;
      }
      if (city != null) {
        data['city'] = city;
      }

      final response = await _apiService.client.patch<Map<String, dynamic>>(
        '/user/me',
        data: data,
      );
      return User.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<String>> saveIntent(List<String> intents) async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/user/intent',
        data: {'intents': intents},
      );
      final result = response.data!['intents'];
      if (result is List) {
        return result.whereType<String>().toList(growable: false);
      }
      return intents;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> logout() async {
    try {
      await _apiService.client.post<Map<String, dynamic>>('/auth/logout');
    } on DioException catch (error) {
      if (error.response?.statusCode != 401) {
        throw ApiException.fromDio(error);
      }
    } finally {
      await _storageService.clearTokens();
    }
  }

  /// Restores the saved session.
  ///
  /// Returns the signed-in [User], or `null` when there is no usable session
  /// (no saved tokens, or the server rejected them).
  ///
  /// Throws [SessionRestoreException] when the session could not be checked
  /// because of a network error, timeout, 429 or 5xx. The tokens are kept, so
  /// the caller can offer a retry instead of signing the customer out.
  Future<User?> restoreSession() async {
    if (!await _hasSavedTokens()) {
      return null;
    }

    await warmProductionApi();

    ApiException? transientFailure;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await me();
      } on ApiException catch (error) {
        if (_isTransientError(error)) {
          transientFailure = error;
          if (attempt == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 800));
            continue;
          }
          break;
        }
        // Not transient. A 401 already went through the ApiService refresh
        // interceptor, which wipes the tokens if the refresh token was
        // rejected. Try one explicit refresh for other auth failures.
        final refresh = await _tryRefreshSession();
        if (refresh == _RefreshOutcome.transient) {
          transientFailure = error;
          break;
        }
        if (refresh == _RefreshOutcome.refreshed) {
          try {
            return await me();
          } on ApiException catch (retryError) {
            if (_isTransientError(retryError)) {
              transientFailure = retryError;
              break;
            }
          }
        }
        return null;
      }
    }

    // Tokens may have been wiped meanwhile (refresh rejected): signed out.
    if (transientFailure != null && await _hasSavedTokens()) {
      throw SessionRestoreException(transientFailure);
    }
    return null;
  }

  Future<bool> _hasSavedTokens() async {
    final accessToken = await _storageService.readAccessToken();
    final refreshToken = await _storageService.readRefreshToken();
    return (accessToken != null && accessToken.isNotEmpty) ||
        (refreshToken != null && refreshToken.isNotEmpty);
  }

  bool _isTransientError(ApiException error) {
    if (error.isTransient || error.code == 'RATE_LIMITED') {
      return true;
    }
    final message = error.message.toLowerCase();
    return message.contains('internet') ||
        message.contains('waking up') ||
        message.contains('timeout') ||
        message.contains('connection') ||
        (error.statusCode == null && message.contains('something went wrong'));
  }

  Future<_RefreshOutcome> _tryRefreshSession() async {
    final refreshToken = await _storageService.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      return _RefreshOutcome.rejected;
    }
    final refreshDio = Dio(
      BaseOptions(
        baseUrl: resolveApiBaseUrl(),
        connectTimeout: const Duration(seconds: 25),
        receiveTimeout: const Duration(seconds: 25),
        sendTimeout: const Duration(seconds: 25),
        responseType: ResponseType.json,
      ),
    );
    try {
      final response = await refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final result = RefreshTokenResult.fromJson(response.data!);
      await _storageService.saveAccessToken(result.accessToken);
      return _RefreshOutcome.refreshed;
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        await _storageService.clearTokens();
        return _RefreshOutcome.rejected;
      }
      return ApiException.fromDio(error).isTransient
          ? _RefreshOutcome.transient
          : _RefreshOutcome.rejected;
    }
  }
}

enum _RefreshOutcome { refreshed, rejected, transient }

/// The saved session could not be verified because the server was
/// unreachable or failing. The tokens are still stored; retrying may succeed.
class SessionRestoreException implements Exception {
  const SessionRestoreException(this.cause);

  final ApiException cause;

  @override
  String toString() => 'SessionRestoreException: ${cause.message}';
}

@riverpod
AuthService authService(Ref ref) {
  return AuthService(
    apiService: ref.watch(apiServiceProvider),
    storageService: ref.watch(storageServiceProvider),
  );
}
