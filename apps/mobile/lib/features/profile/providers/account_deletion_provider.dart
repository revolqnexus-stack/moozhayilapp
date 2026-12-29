import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_service.dart';
import '../../../core/services/storage_service.dart';

/// Self-service account deletion (DELETE /v1/user/me).
///
/// The API soft-deletes the user and revokes every session. Clearing local
/// tokens afterwards resets auth state, which routes to sign-in.
class AccountDeletionRepository {
  const AccountDeletionRepository(this._ref);

  final Ref _ref;

  /// Deletes the account on the server. Call [signOutLocally] afterwards.
  Future<void> deleteAccount() async {
    try {
      await _ref.read(apiServiceProvider).client.delete<dynamic>('/user/me');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  /// Drops the (now revoked) tokens; auth state resets and routes to sign-in.
  Future<void> signOutLocally() =>
      _ref.read(storageServiceProvider).clearTokens();
}

final accountDeletionRepositoryProvider = Provider<AccountDeletionRepository>(
  AccountDeletionRepository.new,
);
