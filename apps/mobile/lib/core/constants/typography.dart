import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'colors.dart';

/// Moozhayil type system — two families, one scale.
///
/// CORMORANT GARAMOND (serif) — display and headings only. Upright, never
/// italic. Weights 400 (and 300 for the largest display sizes).
///
/// INTER (sans) — every functional element: body, labels, inputs, buttons,
/// prices. Weights 400 and 500 only (both are bundled).
///
/// THE SCALE (px / line-height):
///   Serif   display 32/1.2 · h1 26/1.25 · h2 22/1.25 · h3 18/1.3 · product 16/1.3
///   Sans    bodyLG 16/1.5 · body 14/1.5 · bodySM 13/1.45 · caption 12/1.4
///           label 12/1.3 (500) · micro 11/1.3 (500, uppercase eyebrows)
///           button 15/1.2 (500) · price 20 / 15 / 13 (tabular)
///
/// Every style uses even leading distribution and a line height ≥ 1.2 so the
/// tall Cormorant ascenders are never clipped at the top of a card.
abstract final class AppTypography {
  static const _even = TextLeadingDistribution.even;

  static TextStyle _serif({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.25,
    double letterSpacing = 0,
    Color color = AppColors.textPrimary,
  }) {
    return GoogleFonts.cormorantGaramond(
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontStyle: FontStyle.normal,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      decoration: TextDecoration.none,
    ).copyWith(leadingDistribution: _even);
  }

  static TextStyle _sans({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.5,
    double letterSpacing = 0,
    Color color = AppColors.textPrimary,
  }) {
    return GoogleFonts.inter(
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      color: color,
      decoration: TextDecoration.none,
    ).copyWith(leadingDistribution: _even);
  }

  // ── Serif: display + headings ─────────────────────────────────────────────

  /// Hero banner line (largest size in the app).
  static final TextStyle displayXL = _serif(
    fontSize: 40,
    fontWeight: FontWeight.w300,
    height: 1.15,
  );

  /// Display — screen heroes, success screens.
  static final TextStyle displayLG = _serif(fontSize: 32, height: 1.2);

  /// h1 — screen titles.
  static final TextStyle headingXL = _serif(fontSize: 26, height: 1.25);
  static final TextStyle headingLG = _serif(fontSize: 26, height: 1.25);

  /// h2 — section titles.
  static final TextStyle headingMD = _serif(fontSize: 22, height: 1.25);

  /// h3 — card titles.
  static final TextStyle headingSM = _serif(fontSize: 18, height: 1.3);

  /// Product names on cards and lines.
  static final TextStyle productName = _serif(fontSize: 16, height: 1.3);

  /// Header wordmark.
  static final TextStyle brandWordmark = _serif(
    fontSize: 18,
    height: 1.2,
    letterSpacing: 1.2,
  );

  /// Alias of [displayLG] kept for existing call sites.
  static final TextStyle screenTitle = displayLG;

  /// Former italic display helper. Italics were removed from the system; this
  /// now returns the upright serif at the requested size.
  static TextStyle displayItalic(double fontSize, {Color? color}) {
    return _serif(
      fontSize: fontSize,
      height: 1.2,
      color: color ?? AppColors.textPrimary,
    );
  }

  /// Serif note for short editorial lines (empty states, quotes). Upright.
  static final TextStyle editorialNote = _serif(
    fontSize: 18,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  // ── Sans: body ────────────────────────────────────────────────────────────

  static final TextStyle uiBodyLG = _sans(
    fontSize: 16,
    color: AppColors.textSecondary,
  );

  static final TextStyle uiBodyMD = _sans(
    fontSize: 14,
    color: AppColors.textSecondary,
  );

  static final TextStyle uiBodySM = _sans(
    fontSize: 13,
    height: 1.45,
    color: AppColors.textSecondary,
  );

  // ── Sans: labels ──────────────────────────────────────────────────────────

  /// Field labels and metadata labels.
  static final TextStyle uiLabel = _sans(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0.2,
    color: AppColors.textSecondary,
  );

  static final TextStyle uiCaption = _sans(
    fontSize: 12,
    height: 1.4,
    color: AppColors.textSecondary,
  );

  /// Uppercase eyebrows and badges.
  static final TextStyle uiMicro = _sans(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0.8,
    color: AppColors.textSecondary,
  );

  // ── Sans: buttons ─────────────────────────────────────────────────────────

  static final TextStyle buttonLabel = _sans(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.2,
    color: AppColors.cream,
  );

  static final TextStyle buttonLabelSM = _sans(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 1.2,
    letterSpacing: 0.2,
    color: AppColors.cream,
  );

  // ── Sans: prices ──────────────────────────────────────────────────────────

  static const _tabular = [FontFeature.tabularFigures()];

  static final TextStyle priceLG = _sans(
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.2,
  ).copyWith(fontFeatures: _tabular);

  static final TextStyle priceMD = _sans(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.2,
  ).copyWith(fontFeatures: _tabular);

  static final TextStyle priceSM = _sans(
    fontSize: 13,
    height: 1.2,
    color: AppColors.textSecondary,
  ).copyWith(fontFeatures: _tabular);

  /// Aligned rupee amounts in lists and breakdowns.
  static final TextStyle priceTabular = _sans(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.3,
  ).copyWith(fontFeatures: _tabular);
}
