import 'package:flutter/material.dart';

import '../../core/constants/colors.dart';
import '../../core/constants/motion.dart';
import '../../core/constants/radii.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/models/cart.dart';
import '../../core/models/price_quote.dart';
import '../../core/utils/indian_format.dart';
import '../icons/app_icons.dart';

/// Itemised jewellery price: gold value (rate × weight), making, stones,
/// GST 3%, optional shipping row, total.
class PriceBreakdown {
  const PriceBreakdown({
    required this.goldValuePaise,
    required this.makingPaise,
    required this.stonePaise,
    required this.gstPaise,
    required this.totalPaise,
    this.ratePerGramPaise,
    this.totalWeightGrams,
    this.makingWaiverPaise = 0,
  });

  final int goldValuePaise;

  /// Making charges incl. wastage (as billed by the showroom).
  final int makingPaise;
  final int stonePaise;
  final int gstPaise;
  final int totalPaise;
  final int? ratePerGramPaise;
  final double? totalWeightGrams;
  final int makingWaiverPaise;

  /// Sums available bag lines; uses the live quote total when present so the
  /// total always matches what will be charged.
  factory PriceBreakdown.fromCart(CartSummary cart, {PriceQuote? quote}) {
    var gold = 0, making = 0, stone = 0, gst = 0, total = 0;
    var grams = 0.0;
    int? rate;
    final purities = <String>{};
    final rates = <int>{};
    for (final item in cart.items.where((i) => i.isAvailable)) {
      final p = item.product.price;
      final q = item.quantity;
      gold += p.goldValuePaise * q;
      making += (p.makingChargePaise + p.wastagePaise) * q;
      stone += p.stoneValuePaise * q;
      gst += p.gstPaise * q;
      total += p.totalPaise * q;
      grams += (double.tryParse(item.product.weightGrams) ?? 0) * q;
      purities.add(item.product.purity);
      rates.add(p.rateUsedPaise);
    }
    // "₹X/g × Y g" is only true when every line uses the same rate, i.e.
    // the same purity. Mixed bags (22K + 18K) show no rate note.
    if (purities.length == 1 && rates.length == 1) rate = rates.single;
    final b = quote?.breakdown;
    if (b != null) {
      return PriceBreakdown(
        goldValuePaise: b.goldValuePaise,
        makingPaise: b.makingChargePaise + b.wastagePaise,
        stonePaise: b.stoneValuePaise,
        gstPaise: b.gstPaise,
        totalPaise: quote!.totalPaise,
        ratePerGramPaise: rate,
        totalWeightGrams: grams,
        makingWaiverPaise: b.makingWaiverPaise,
      );
    }
    return PriceBreakdown(
      goldValuePaise: gold,
      makingPaise: making,
      stonePaise: stone,
      gstPaise: gst,
      totalPaise: quote?.totalPaise ?? total,
      ratePerGramPaise: rate,
      totalWeightGrams: grams,
    );
  }
}

/// Collapsible card. Collapsed shows just the total row.
class PriceBreakdownCard extends StatefulWidget {
  const PriceBreakdownCard({
    super.key,
    required this.breakdown,
    this.initiallyExpanded = false,
    this.showShipping = false,
    this.extraRows = const [],
    this.totalLabel = 'Total',
  });

  final PriceBreakdown breakdown;
  final bool initiallyExpanded;

  /// Adds "Insured shipping · Free".
  final bool showShipping;

  /// Rows appended before the total (e.g. "My Gold applied").
  final List<(String, String, Color?)> extraRows;
  final String totalLabel;

  @override
  State<PriceBreakdownCard> createState() => _PriceBreakdownCardState();
}

class _PriceBreakdownCardState extends State<PriceBreakdownCard> {
  late bool _expanded = widget.initiallyExpanded;

  String _inr(int paise) => IndianFormat.formatInrPaise(paise);

  @override
  Widget build(BuildContext context) {
    final b = widget.breakdown;
    final rateNote =
        (b.ratePerGramPaise != null &&
            b.totalWeightGrams != null &&
            b.totalWeightGrams! > 0)
        ? '${_inr(b.ratePerGramPaise!)}/g \u00d7 '
              '${IndianFormat.formatGramsDouble(b.totalWeightGrams!)}'
        : null;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.card),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Price details',
                      style: AppTypography.headingSM,
                    ),
                  ),
                  Text(
                    _expanded ? 'Hide' : 'View breakdown',
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.brandBurgundy,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0,
                    duration: AppMotion.normal,
                    child: const Icon(
                      AppIcons.chevronDown,
                      size: 18,
                      color: AppColors.brandBurgundy,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: AppMotion.normal,
            curve: AppMotion.standard,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      0,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: Column(
                      children: [
                        _Row(
                          'Gold value',
                          _inr(b.goldValuePaise),
                          note: rateNote,
                        ),
                        _Row('Making charges', _inr(b.makingPaise)),
                        if (b.makingWaiverPaise > 0)
                          _Row(
                            'Making-charge benefit',
                            '\u2212${_inr(b.makingWaiverPaise)}',
                            color: AppColors.success,
                          ),
                        if (b.stonePaise > 0)
                          _Row('Stone charges', _inr(b.stonePaise)),
                        _Row('GST (3%)', _inr(b.gstPaise)),
                        if (widget.showShipping)
                          const _Row(
                            'Insured shipping',
                            'Free',
                            color: AppColors.success,
                          ),
                        for (final (label, value, color) in widget.extraRows)
                          _Row(label, value, color: color),
                      ],
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.totalLabel,
                    style: AppTypography.uiBodyLG.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      // Totals keep paise so the shown amount is the
                      // charged amount.
                      IndianFormat.formatInrPaise(
                        b.totalPaise,
                        showPaise: true,
                      ),
                      maxLines: 1,
                      style: AppTypography.priceLG,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.note, this.color});

  final String label;
  final String value;
  final String? note;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTypography.uiBodyMD),
                if (note != null) Text(note!, style: AppTypography.uiCaption),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.priceTabular.copyWith(
                color: color ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
