// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'installment_ledger.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InstallmentLedger _$InstallmentLedgerFromJson(
  Map<String, dynamic> json,
) => _InstallmentLedger(
  goalId: json['goal_id'] as String,
  schemeType: json['scheme_type'] as String,
  openEnded: json['open_ended'] as bool? ?? false,
  summary: InstallmentSummary.fromJson(json['summary'] as Map<String, dynamic>),
  installments:
      (json['installments'] as List<dynamic>?)
          ?.map((e) => LedgerInstallment.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <LedgerInstallment>[],
  receipts:
      (json['receipts'] as List<dynamic>?)
          ?.map((e) => LedgerReceipt.fromJson(e as Map<String, dynamic>))
          .toList() ??
      const <LedgerReceipt>[],
);

Map<String, dynamic> _$InstallmentLedgerToJson(_InstallmentLedger instance) =>
    <String, dynamic>{
      'goal_id': instance.goalId,
      'scheme_type': instance.schemeType,
      'open_ended': instance.openEnded,
      'summary': instance.summary,
      'installments': instance.installments,
      'receipts': instance.receipts,
    };

_InstallmentSummary _$InstallmentSummaryFromJson(Map<String, dynamic> json) =>
    _InstallmentSummary(
      totalInstallments: (json['total_installments'] as num?)?.toInt(),
      paidCount: (json['paid_count'] as num?)?.toInt() ?? 0,
      remainingCount: (json['remaining_count'] as num?)?.toInt(),
      paidAmountPaise: (json['paid_amount_paise'] as num?)?.toInt() ?? 0,
      gramsPaid: json['grams_paid'] as String? ?? '0.0000',
      nextDueDate: json['next_due_date'] as String?,
      overdueCount: (json['overdue_count'] as num?)?.toInt() ?? 0,
      hasPaymentProcessing: json['has_payment_processing'] as bool? ?? false,
      planStatus: json['plan_status'] as String? ?? 'active',
    );

Map<String, dynamic> _$InstallmentSummaryToJson(_InstallmentSummary instance) =>
    <String, dynamic>{
      'total_installments': instance.totalInstallments,
      'paid_count': instance.paidCount,
      'remaining_count': instance.remainingCount,
      'paid_amount_paise': instance.paidAmountPaise,
      'grams_paid': instance.gramsPaid,
      'next_due_date': instance.nextDueDate,
      'overdue_count': instance.overdueCount,
      'has_payment_processing': instance.hasPaymentProcessing,
      'plan_status': instance.planStatus,
    };

_LedgerInstallment _$LedgerInstallmentFromJson(Map<String, dynamic> json) =>
    _LedgerInstallment(
      number: (json['number'] as num).toInt(),
      dueDate: json['due_date'] as String,
      status: json['status'] as String,
      amountDuePaise: (json['amount_due_paise'] as num).toInt(),
      amountPaidPaise: (json['amount_paid_paise'] as num?)?.toInt() ?? 0,
      daysOverdue: (json['days_overdue'] as num?)?.toInt() ?? 0,
      receipts:
          (json['receipts'] as List<dynamic>?)
              ?.map((e) => LedgerReceipt.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <LedgerReceipt>[],
      lastFailure: json['last_failure'] == null
          ? null
          : LedgerFailure.fromJson(
              json['last_failure'] as Map<String, dynamic>,
            ),
    );

Map<String, dynamic> _$LedgerInstallmentToJson(_LedgerInstallment instance) =>
    <String, dynamic>{
      'number': instance.number,
      'due_date': instance.dueDate,
      'status': instance.status,
      'amount_due_paise': instance.amountDuePaise,
      'amount_paid_paise': instance.amountPaidPaise,
      'days_overdue': instance.daysOverdue,
      'receipts': instance.receipts,
      'last_failure': instance.lastFailure,
    };

_LedgerReceipt _$LedgerReceiptFromJson(Map<String, dynamic> json) =>
    _LedgerReceipt(
      receiptNumber: json['receipt_number'] as String,
      contributionId: json['contribution_id'] as String,
      amountPaise: (json['amount_paise'] as num).toInt(),
      gramsCredited: json['grams_credited'] as String?,
      goldRatePerGramPaise: (json['gold_rate_per_gram_paise'] as num).toInt(),
      paidAt: json['paid_at'] as String,
      channel: json['channel'] as String? ?? 'app',
      transactionId: json['transaction_id'] as String?,
      providerPaymentId: json['provider_payment_id'] as String?,
      providerOrderId: json['provider_order_id'] as String?,
    );

Map<String, dynamic> _$LedgerReceiptToJson(_LedgerReceipt instance) =>
    <String, dynamic>{
      'receipt_number': instance.receiptNumber,
      'contribution_id': instance.contributionId,
      'amount_paise': instance.amountPaise,
      'grams_credited': instance.gramsCredited,
      'gold_rate_per_gram_paise': instance.goldRatePerGramPaise,
      'paid_at': instance.paidAt,
      'channel': instance.channel,
      'transaction_id': instance.transactionId,
      'provider_payment_id': instance.providerPaymentId,
      'provider_order_id': instance.providerOrderId,
    };

_LedgerFailure _$LedgerFailureFromJson(Map<String, dynamic> json) =>
    _LedgerFailure(at: json['at'] as String, reason: json['reason'] as String?);

Map<String, dynamic> _$LedgerFailureToJson(_LedgerFailure instance) =>
    <String, dynamic>{'at': instance.at, 'reason': instance.reason};
