import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/gold_balance.dart';
import '../../../core/models/product.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/indian_format.dart';
import '../../auth/providers/auth_provider.dart';

part 'gold_balance_provider.g.dart';

class GoldBalanceRepository {
  const GoldBalanceRepository(this._apiService);

  final ApiService _apiService;

  Future<GoldBalance> getBalance() async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/gold-balance',
      );
      return GoldBalance.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  /// Public 22K rate (no auth) for signed-out surfaces.
  ///
  /// Returns null when the endpoint fails or reports no usable rate.
  Future<GoldRateUsed?> getPublicRate({String purity = '22k'}) async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/gold-rate',
      );
      final rates = response.data?['rates'];
      if (rates is! Map) return null;
      final rate = rates[purity];
      if (rate is! Map) return null;
      final paise = (rate['rate_per_gram_paise'] as num?)?.toInt() ?? 0;
      if (paise <= 0) return null;
      return GoldRateUsed(
        purity: purity,
        ratePaise: paise,
        rateDisplay:
            rate['rate_display'] as String? ??
            '${IndianFormat.formatInrPaise(paise)}/g',
        updatedAt: rate['updated_at'] as String? ?? '',
        isStale: rate['is_stale'] as bool?,
        staleAfterSeconds: (rate['stale_after_seconds'] as num?)?.toInt(),
      );
    } catch (_) {
      // DioException, malformed payloads: treat as "rate unavailable".
      return null;
    }
  }

  Future<GoldLedgerResponse> getLedger({String? goalId}) async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/gold-balance/ledger',
        queryParameters: {'goal_id': ?goalId, 'limit': 20},
      );
      return GoldLedgerResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<List<Product>> getRedeemableProducts() async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/gold-balance/redeemable-products',
        queryParameters: {'limit': 20},
      );
      final data = response.data!['data'] as List<dynamic>;
      return data
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<PendingContributionsResponse> getPendingContributions() async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/contributions/pending',
      );
      return PendingContributionsResponse.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

@riverpod
GoldBalanceRepository goldBalanceRepository(Ref ref) {
  return GoldBalanceRepository(ref.watch(apiServiceProvider));
}

@riverpod
Future<GoldBalance> goldBalance(Ref ref) async {
  if (watchSignedInUserId(ref) == null) {
    // Signed-out: show the public rate. A zero rate means "unavailable"
    // to GoldRateLabel, never "₹0/g".
    final publicRate = await ref
        .watch(goldBalanceRepositoryProvider)
        .getPublicRate();
    return GoldBalance(
      totalGrams: '0.0000',
      totalGramsDisplay: IndianFormat.formatGrams('0'),
      totalValuePaise: 0,
      totalValueDisplay: IndianFormat.formatInrPaise(0),
      rateUsed:
          publicRate ??
          const GoldRateUsed(
            purity: '22k',
            ratePaise: 0,
            rateDisplay: '',
            updatedAt: '',
          ),
    );
  }

  return ref.watch(goldBalanceRepositoryProvider).getBalance();
}

@riverpod
Future<GoldLedgerResponse> goldLedger(Ref ref) async {
  if (watchSignedInUserId(ref) == null) {
    return const GoldLedgerResponse(data: [], hasMore: false);
  }

  return ref.watch(goldBalanceRepositoryProvider).getLedger();
}

@riverpod
Future<List<Product>> redeemableProducts(Ref ref) async {
  if (watchSignedInUserId(ref) == null) {
    return const [];
  }

  return ref.watch(goldBalanceRepositoryProvider).getRedeemableProducts();
}

@riverpod
Future<PendingContributionsResponse> pendingContributions(Ref ref) async {
  if (watchSignedInUserId(ref) == null) {
    return const PendingContributionsResponse(pending: []);
  }

  return ref.watch(goldBalanceRepositoryProvider).getPendingContributions();
}
