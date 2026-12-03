/// Itemised totals of a quote (sum of line × quantity).
class QuoteBreakdown {
  const QuoteBreakdown({
    required this.goldValuePaise,
    required this.makingChargePaise,
    required this.wastagePaise,
    required this.stoneValuePaise,
    required this.gstPaise,
    required this.makingWaiverPaise,
  });

  final int goldValuePaise;
  final int makingChargePaise;
  final int wastagePaise;
  final int stoneValuePaise;
  final int gstPaise;
  final int makingWaiverPaise;

  static QuoteBreakdown? fromLines(Object? raw) {
    if (raw is! List || raw.isEmpty) return null;
    var gold = 0, making = 0, wastage = 0, stone = 0, gst = 0, waiver = 0;
    for (final line in raw) {
      if (line is! Map) continue;
      final qty = (line['quantity'] as num?)?.toInt() ?? 1;
      int v(String key) => ((line[key] as num?)?.toInt() ?? 0) * qty;
      gold += v('gold_value_paise');
      making += v('making_charge_paise');
      wastage += v('wastage_paise');
      stone += v('stone_value_paise');
      gst += v('gst_paise');
      waiver += v('mc_waiver_paise');
    }
    return QuoteBreakdown(
      goldValuePaise: gold,
      makingChargePaise: making,
      wastagePaise: wastage,
      stoneValuePaise: stone,
      gstPaise: gst,
      makingWaiverPaise: waiver,
    );
  }
}

class PriceQuote {
  const PriceQuote({
    required this.quoteId,
    required this.serverTime,
    required this.priceValidUntil,
    required this.totalPaise,
    required this.totalDisplay,
    this.kycGrossTotalPaise,
    this.breakdown,
  });

  final String quoteId;
  final String serverTime;
  final String priceValidUntil;
  final int totalPaise;
  final String totalDisplay;
  final int? kycGrossTotalPaise;

  /// Present when the API returns quote lines.
  final QuoteBreakdown? breakdown;

  factory PriceQuote.fromJson(Map<String, dynamic> json) {
    return PriceQuote(
      quoteId: json['quote_id'] as String,
      serverTime: json['server_time'] as String,
      priceValidUntil: json['price_valid_until'] as String,
      totalPaise: (json['total_paise'] as num).toInt(),
      totalDisplay: json['total_display'] as String,
      kycGrossTotalPaise: (json['kyc_gross_total_paise'] as num?)?.toInt(),
      breakdown: QuoteBreakdown.fromLines(json['lines']),
    );
  }
}
