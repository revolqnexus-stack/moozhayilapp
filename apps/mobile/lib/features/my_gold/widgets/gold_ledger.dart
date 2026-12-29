import 'package:flutter/material.dart';

import '../../../core/animations/staggered_list_item.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/gold_balance.dart';
import '../../../core/utils/indian_format.dart';
import '../../goals/widgets/installment_ledger_section.dart'
    show formatIstInstant;

/// Customer label for a gold ledger entry type (API LedgerEntryType).
String goldLedgerEntryLabel(String entryType) {
  return switch (entryType) {
    'contribution_credit' => 'Instalment credit',
    'bonus_credit' => 'Bonus gold',
    'redemption_debit' => 'Redemption',
    'refund_credit' => 'Refund',
    'manual_adjustment_credit' => 'Adjustment credit',
    'manual_adjustment_debit' => 'Adjustment debit',
    _ => _sentenceCase(entryType),
  };
}

String _sentenceCase(String raw) {
  final text = raw.replaceAll('_', ' ').trim();
  if (text.isEmpty) return 'Gold entry';
  return '${text[0].toUpperCase()}${text.substring(1).toLowerCase()}';
}

/// Activity list on My Gold. The section heading lives on the screen.
class GoldLedgerList extends StatelessWidget {
  const GoldLedgerList({super.key, required this.entries});

  final List<GoldLedgerEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return Text(
        'No gold activity yet. Your instalments will appear here.',
        style: AppTypography.uiBodySM.copyWith(color: AppColors.slateMist),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < entries.length; i++)
          StaggeredListItem(
            index: i,
            baseDelay: const Duration(milliseconds: 40),
            child: _GoldLedgerRow(
              entry: entries[i],
              showDivider: i < entries.length - 1,
            ),
          ),
      ],
    );
  }
}

class _GoldLedgerRow extends StatelessWidget {
  const _GoldLedgerRow({required this.entry, required this.showDivider});

  final GoldLedgerEntry entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final micro = IndianFormat.parseGramsToMicro4(entry.gramsDelta);
    final isDebit = entry.entryType.endsWith('_debit') || micro < 0;
    final grams = IndianFormat.formatGramsFromMicro(micro.abs());
    // U+2212 minus sign reads better than a hyphen next to tabular digits.
    final signedGrams = '${isDebit ? '\u2212' : '+'}$grams';

    final date = formatIstInstant(entry.postedAt).split(',').first;
    final amount = entry.amountPaise;
    final subtitle = amount == null
        ? date
        : '$date \u00b7 ${IndianFormat.formatInrPaise(amount.abs())}';

    final label = goldLedgerEntryLabel(entry.entryType);

    return Semantics(
      label: '$label, ${isDebit ? 'minus' : 'plus'} $grams, $subtitle',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        decoration: showDivider
            ? const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.smokeLine)),
              )
            : null,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTypography.uiBodyMD),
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
            const SizedBox(width: AppSpacing.sm),
            Text(
              signedGrams,
              style: AppTypography.priceTabular.copyWith(
                color: isDebit ? AppColors.textPrimary : AppColors.successFill,
              ),
              textAlign: TextAlign.end,
            ),
          ],
        ),
      ),
    );
  }
}
