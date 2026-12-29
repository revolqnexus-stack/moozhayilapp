import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/editorial/editorial_panel.dart';
import '../../../components/editorial/section_header.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/progress/linear_progress_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/installment_ledger.dart';
import '../../../core/utils/indian_format.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "1 Dec 2026" from a YYYY-MM-DD date-only string.
String formatLedgerDate(String dateOnly) {
  final parts = dateOnly.split('-');
  if (parts.length != 3) return dateOnly;
  final month = int.tryParse(parts[1]) ?? 1;
  final day = int.tryParse(parts[2]) ?? 1;
  return '$day ${_months[(month - 1).clamp(0, 11)]} ${parts[0]}';
}

/// "Dec 2026" from a YYYY-MM-DD date-only string.
String formatLedgerMonth(String dateOnly) {
  final parts = dateOnly.split('-');
  if (parts.length < 2) return dateOnly;
  final month = int.tryParse(parts[1]) ?? 1;
  return '${_months[(month - 1).clamp(0, 11)]} ${parts[0]}';
}

/// "2 Nov 2026, 10:32 am IST" from an ISO instant.
String formatIstInstant(String iso) {
  final parsed = DateTime.tryParse(iso);
  if (parsed == null) return iso;
  final ist = parsed.toUtc().add(const Duration(hours: 5, minutes: 30));
  final hour12 = ist.hour % 12 == 0 ? 12 : ist.hour % 12;
  final minute = ist.minute.toString().padLeft(2, '0');
  final meridiem = ist.hour < 12 ? 'am' : 'pm';
  return '${ist.day} ${_months[ist.month - 1]} ${ist.year}, $hour12:$minute $meridiem IST';
}

({String label, Color color}) installmentStatusStyle(LedgerInstallment row) {
  switch (row.status) {
    case 'paid':
      return (label: 'Paid', color: AppColors.successFill);
    case 'partially_paid':
      return (label: 'Partly paid', color: AppColors.warningFill);
    case 'processing':
      return (label: 'Confirming', color: AppColors.goldDeep);
    case 'due':
      return (label: 'Due', color: AppColors.warningFill);
    case 'overdue':
      return (
        label: row.daysOverdue > 0
            ? 'Overdue · ${row.daysOverdue}d'
            : 'Overdue',
        color: AppColors.errorFill,
      );
    case 'missed':
      return (label: 'Missed', color: AppColors.errorFill);
    case 'cancelled':
      return (label: 'Closed', color: AppColors.textMuted);
    default:
      return (label: 'Upcoming', color: AppColors.textMuted);
  }
}

/// Customer label for a contribution's status (API ContributionStatus).
({String label, Color color}) contributionStatusStyle(String status) {
  switch (status) {
    case 'completed':
      return (label: 'Paid', color: AppColors.successFill);
    case 'processing':
    case 'pending_payment':
      return (label: 'Confirming', color: AppColors.goldDeep);
    case 'scheduled':
      return (label: 'Scheduled', color: AppColors.textMuted);
    case 'payment_failed':
      return (label: 'Payment failed', color: AppColors.errorFill);
    case 'cancelled':
      return (label: 'Cancelled', color: AppColors.textMuted);
    case 'refunded':
      return (label: 'Refunded', color: AppColors.textMuted);
    default:
      final text = status.replaceAll('_', ' ').trim();
      return (
        label: text.isEmpty
            ? 'Unknown'
            : '${text[0].toUpperCase()}${text.substring(1)}',
        color: AppColors.textMuted,
      );
  }
}

/// Month-by-month schedule for a plan, built by the server from verified
/// payments. Paid rows open a receipt.
class InstallmentLedgerSection extends StatefulWidget {
  const InstallmentLedgerSection({
    super.key,
    required this.ledger,
    required this.goalName,
  });

  final InstallmentLedger ledger;
  final String goalName;

  @override
  State<InstallmentLedgerSection> createState() =>
      _InstallmentLedgerSectionState();
}

class _InstallmentLedgerSectionState extends State<InstallmentLedgerSection> {
  static const _collapsedCount = 6;
  var _expanded = false;

  @override
  Widget build(BuildContext context) {
    final ledger = widget.ledger;
    final rows = ledger.installments;
    final visible = _expanded || rows.length <= _collapsedCount + 1
        ? rows
        : _windowAroundNext(rows);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          eyebrow: 'Instalments',
          title: ledger.openEnded ? 'Monthly deposits' : 'Payment schedule',
        ),
        const SizedBox(height: AppSpacing.md),
        _LedgerSummary(ledger: ledger),
        const SizedBox(height: AppSpacing.md),
        ...visible.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: _InstallmentRow(
              row: row,
              openEnded: ledger.openEnded,
              onOpenReceipt: (receipt) => showInstallmentReceiptSheet(
                context: context,
                receipt: receipt,
                goalName: widget.goalName,
                installmentLabel: ledger.openEnded
                    ? formatLedgerMonth(row.dueDate)
                    : 'Instalment ${row.number}',
              ),
            ),
          ),
        ),
        if (visible.length < rows.length)
          Center(
            child: GhostButton(
              label: 'Show all ${rows.length}',
              onTap: () => setState(() => _expanded = true),
            ),
          ),
      ],
    );
  }

  /// Keeps the list short: the last paid rows plus the next unpaid ones.
  List<LedgerInstallment> _windowAroundNext(List<LedgerInstallment> rows) {
    if (widget.ledger.openEnded) {
      return rows.take(_collapsedCount).toList();
    }
    final nextIndex = rows.indexWhere((row) => row.status != 'paid');
    final anchor = nextIndex < 0 ? rows.length - 1 : nextIndex;
    final start = (anchor - 2).clamp(0, rows.length);
    final end = (start + _collapsedCount).clamp(0, rows.length);
    return rows.sublist(start, end);
  }
}

class _LedgerSummary extends StatelessWidget {
  const _LedgerSummary({required this.ledger});

  final InstallmentLedger ledger;

  @override
  Widget build(BuildContext context) {
    final summary = ledger.summary;
    final total = summary.totalInstallments;
    final percent = total == null || total == 0
        ? 0
        : ((summary.paidCount / total) * 100).round();

    final headline = total == null
        ? '${summary.paidCount} ${summary.paidCount == 1 ? 'month' : 'months'} on target'
        : '${summary.paidCount} of $total paid';

    String? notice;
    Color noticeColor = AppColors.textSecondary;
    if (summary.hasPaymentProcessing) {
      notice = 'A payment is being confirmed with your bank.';
      noticeColor = AppColors.goldDeep;
    } else if (summary.overdueCount > 0) {
      notice = summary.overdueCount == 1
          ? '1 instalment is overdue.'
          : '${summary.overdueCount} instalments are overdue.';
      noticeColor = AppColors.errorFill;
    }

    return EditorialPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(headline, style: AppTypography.headingSM),
          if (total != null) ...[
            const SizedBox(height: AppSpacing.sm),
            LinearProgressBar(percent: percent, height: 6),
          ],
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _SummaryStat(
                  label: 'Paid',
                  value: IndianFormat.formatInrPaise(summary.paidAmountPaise),
                ),
              ),
              Expanded(
                child: _SummaryStat(
                  label: 'Gold saved',
                  value: IndianFormat.formatGrams(summary.gramsPaid),
                ),
              ),
              Expanded(
                child: _SummaryStat(
                  label: 'Next due',
                  value: summary.nextDueDate == null
                      ? '—'
                      : formatLedgerDate(summary.nextDueDate!),
                ),
              ),
            ],
          ),
          if (notice != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              notice,
              style: AppTypography.uiBodySM.copyWith(color: noticeColor),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: AppTypography.uiMicro.copyWith(
            color: AppColors.textMuted,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(value, style: AppTypography.priceTabular),
      ],
    );
  }
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.row,
    required this.openEnded,
    required this.onOpenReceipt,
  });

  final LedgerInstallment row;
  final bool openEnded;
  final ValueChanged<LedgerReceipt> onOpenReceipt;

  @override
  Widget build(BuildContext context) {
    final style = installmentStatusStyle(row);
    final paid = row.status == 'paid' || row.status == 'partially_paid';
    final receipt = row.receipts.isEmpty ? null : row.receipts.last;

    final title = openEnded
        ? formatLedgerMonth(row.dueDate)
        : 'Instalment ${row.number}';

    final String subtitle;
    if (paid && receipt != null) {
      subtitle =
          'Paid ${formatIstInstant(receipt.paidAt).split(',').first}'
          '${receipt.gramsCredited != null ? ' · ${IndianFormat.formatGrams(receipt.gramsCredited!)}' : ''}';
    } else if (openEnded) {
      subtitle = 'Target ${IndianFormat.formatInrPaise(row.amountDuePaise)}';
    } else {
      subtitle = 'Due ${formatLedgerDate(row.dueDate)}';
    }

    final amount = paid ? row.amountPaidPaise : row.amountDuePaise;

    return EditorialPanel(
      onTap: receipt == null ? null : () => onOpenReceipt(receipt),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.cardPaddingMD,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _NumberSeal(
                number: row.number,
                paid: row.status == 'paid',
                color: style.color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTypography.uiBodyMD),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTypography.uiCaption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    IndianFormat.formatInrPaise(amount),
                    style: AppTypography.priceTabular,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  _StatusPill(label: style.label, color: style.color),
                ],
              ),
            ],
          ),
          if (row.lastFailure != null && !paid) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Last attempt on ${formatIstInstant(row.lastFailure!.at).split(',').first} did not go through.',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.errorFill,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _NumberSeal extends StatelessWidget {
  const _NumberSeal({
    required this.number,
    required this.paid,
    required this.color,
  });

  final int number;
  final bool paid;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: paid ? AppColors.gold : AppColors.pearl,
        border: Border.all(
          color: paid ? AppColors.goldDeep : AppColors.borderStrong,
        ),
      ),
      child: paid
          ? const Icon(AppIcons.check, size: 18, color: AppColors.bgWhite)
          : Text(
              '$number',
              style: AppTypography.uiLabel.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.chip),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label.toUpperCase(),
        style: AppTypography.uiMicro.copyWith(color: color, letterSpacing: 1.1),
      ),
    );
  }
}

Future<void> showInstallmentReceiptSheet({
  required BuildContext context,
  required LedgerReceipt receipt,
  required String goalName,
  required String installmentLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.pureWhite,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.bottomSheet),
      ),
    ),
    builder: (context) => InstallmentReceiptSheet(
      receipt: receipt,
      goalName: goalName,
      installmentLabel: installmentLabel,
    ),
  );
}

class InstallmentReceiptSheet extends StatelessWidget {
  const InstallmentReceiptSheet({
    super.key,
    required this.receipt,
    required this.goalName,
    required this.installmentLabel,
  });

  final LedgerReceipt receipt;
  final String goalName;
  final String installmentLabel;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String)>[
      ('Plan', goalName),
      ('For', installmentLabel),
      ('Amount', IndianFormat.formatInrPaise(receipt.amountPaise)),
      if (receipt.gramsCredited != null)
        ('Gold credited', IndianFormat.formatGrams(receipt.gramsCredited!)),
      (
        'Rate used',
        '${IndianFormat.formatInrPaise(receipt.goldRatePerGramPaise)}/g (22K)',
      ),
      ('Paid on', formatIstInstant(receipt.paidAt)),
      (
        'Paid via',
        receipt.channel == 'showroom' ? 'Showroom' : 'Moozhayil app (Razorpay)',
      ),
      if (receipt.providerPaymentId != null)
        ('Payment ID', receipt.providerPaymentId!),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPaddingLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PAYMENT RECEIPT',
              style: AppTypography.uiMicro.copyWith(
                color: AppColors.goldText,
                letterSpacing: 1.6,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(child: Text('Paid', style: AppTypography.headingMD)),
                const Icon(
                  AppIcons.shield,
                  color: AppColors.successFill,
                  size: 22,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxs),
            GestureDetector(
              onLongPress: () {
                Clipboard.setData(ClipboardData(text: receipt.receiptNumber));
                showPremiumSnackBar(
                  context,
                  'Receipt number copied',
                  haptic: false,
                );
              },
              child: Text(
                receipt.receiptNumber,
                style: AppTypography.uiCaption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            for (final row in rows) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      row.$1,
                      style: AppTypography.uiBodySM.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: SelectableText(
                      row.$2,
                      style: AppTypography.uiBodySM.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const Divider(color: AppColors.smokeLine),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Confirmed by Moozhayil after your payment was verified. Long-press the receipt number to copy it.',
              style: AppTypography.uiCaption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
