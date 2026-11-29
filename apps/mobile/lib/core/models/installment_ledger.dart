// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

part 'installment_ledger.freezed.dart';
part 'installment_ledger.g.dart';

/// Server-built, month-by-month schedule for one plan (GET /goals/:id →
/// `installments`). Paid rows come only from server-verified payments.
@freezed
abstract class InstallmentLedger with _$InstallmentLedger {
  const factory InstallmentLedger({
    @JsonKey(name: 'goal_id') required String goalId,
    @JsonKey(name: 'scheme_type') required String schemeType,
    @JsonKey(name: 'open_ended') @Default(false) bool openEnded,
    required InstallmentSummary summary,
    @Default(<LedgerInstallment>[]) List<LedgerInstallment> installments,
    @Default(<LedgerReceipt>[]) List<LedgerReceipt> receipts,
  }) = _InstallmentLedger;

  factory InstallmentLedger.fromJson(Map<String, dynamic> json) =>
      _$InstallmentLedgerFromJson(json);
}

@freezed
abstract class InstallmentSummary with _$InstallmentSummary {
  const factory InstallmentSummary({
    @JsonKey(name: 'total_installments') int? totalInstallments,
    @JsonKey(name: 'paid_count') @Default(0) int paidCount,
    @JsonKey(name: 'remaining_count') int? remainingCount,
    @JsonKey(name: 'paid_amount_paise') @Default(0) int paidAmountPaise,
    @JsonKey(name: 'grams_paid') @Default('0.0000') String gramsPaid,
    @JsonKey(name: 'next_due_date') String? nextDueDate,
    @JsonKey(name: 'overdue_count') @Default(0) int overdueCount,
    @JsonKey(name: 'has_payment_processing')
    @Default(false)
    bool hasPaymentProcessing,
    @JsonKey(name: 'plan_status') @Default('active') String planStatus,
  }) = _InstallmentSummary;

  factory InstallmentSummary.fromJson(Map<String, dynamic> json) =>
      _$InstallmentSummaryFromJson(json);
}

@freezed
abstract class LedgerInstallment with _$LedgerInstallment {
  const factory LedgerInstallment({
    required int number,
    @JsonKey(name: 'due_date') required String dueDate,
    required String status,
    @JsonKey(name: 'amount_due_paise') required int amountDuePaise,
    @JsonKey(name: 'amount_paid_paise') @Default(0) int amountPaidPaise,
    @JsonKey(name: 'days_overdue') @Default(0) int daysOverdue,
    @Default(<LedgerReceipt>[]) List<LedgerReceipt> receipts,
    @JsonKey(name: 'last_failure') LedgerFailure? lastFailure,
  }) = _LedgerInstallment;

  factory LedgerInstallment.fromJson(Map<String, dynamic> json) =>
      _$LedgerInstallmentFromJson(json);
}

@freezed
abstract class LedgerReceipt with _$LedgerReceipt {
  const factory LedgerReceipt({
    @JsonKey(name: 'receipt_number') required String receiptNumber,
    @JsonKey(name: 'contribution_id') required String contributionId,
    @JsonKey(name: 'amount_paise') required int amountPaise,
    @JsonKey(name: 'grams_credited') String? gramsCredited,
    @JsonKey(name: 'gold_rate_per_gram_paise')
    required int goldRatePerGramPaise,
    @JsonKey(name: 'paid_at') required String paidAt,
    @Default('app') String channel,
    @JsonKey(name: 'transaction_id') String? transactionId,
    @JsonKey(name: 'provider_payment_id') String? providerPaymentId,
    @JsonKey(name: 'provider_order_id') String? providerOrderId,
  }) = _LedgerReceipt;

  factory LedgerReceipt.fromJson(Map<String, dynamic> json) =>
      _$LedgerReceiptFromJson(json);
}

@freezed
abstract class LedgerFailure with _$LedgerFailure {
  const factory LedgerFailure({required String at, String? reason}) =
      _LedgerFailure;

  factory LedgerFailure.fromJson(Map<String, dynamic> json) =>
      _$LedgerFailureFromJson(json);
}
