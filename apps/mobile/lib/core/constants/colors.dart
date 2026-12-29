import 'package:flutter/material.dart';

/// Moozhayil colour tokens.
///
/// The system is deliberately small:
///   ivory background · deep maroon primary · muted gold accent ·
///   near-black text · ONE secondary grey (WCAG AA on every light surface).
///
/// Contrast on [paper] (ivory): text 16:1, textSecondary 6.3:1,
/// goldText 5.5:1, error 6.1:1, maroon 11.3:1. Plain [gold] is 3:1 and is
/// for hairlines, icons and focus rings only, never for body text.
abstract final class AppColors {
  // ── Surfaces ──────────────────────────────────────────────────────────────

  /// Ivory — the app background.
  static const Color paper = Color(0xFFFAF6EF);

  /// Slightly deeper ivory for grouped sections and skeleton bases.
  static const Color pearl = Color(0xFFF3EDE3);

  /// Linen — tertiary surface (chips, selected rows).
  static const Color ivory = Color(0xFFF1E9DC);

  /// Card surface on the ivory background.
  static const Color bgWhite = Color(0xFFFFFFFF);

  /// Deep rosewood — dark editorial grounds.
  static const Color ink = Color(0xFF1F1A17);

  // ── Brand ─────────────────────────────────────────────────────────────────

  /// Deep maroon — the primary colour (CTAs, active nav, links).
  static const Color brandBurgundy = Color(0xFF6B1020);
  static const Color brandPrimary = brandBurgundy;

  /// Pressed maroon.
  static const Color burgundyDeep = Color(0xFF560C19);

  /// Darkest maroon — footer ground, pattern base.
  static const Color burgundyDark = Color(0xFF3A0910);

  /// Ivory used for type on maroon / dark grounds (11:1 on maroon).
  static const Color cream = Color(0xFFFAF6EF);

  // ── Gold accent ───────────────────────────────────────────────────────────

  /// Muted 22K gold — hairlines, icons, focus rings, small accents.
  static const Color gold = Color(0xFFB08A4F);

  /// Gold for text on dark grounds.
  static const Color goldLight = Color(0xFFD9BE8A);

  /// Gold for text on light grounds (passes AA).
  static const Color goldText = Color(0xFF7E5F28);

  /// Pressed / emphasis gold.
  static const Color goldDeep = Color(0xFF8E6E36);

  /// Gold at 15% — faint wash on surfaces.
  static const Color goldTrace = Color(0x26B08A4F);

  // ── Text ──────────────────────────────────────────────────────────────────

  static const Color textPrimary = Color(0xFF1F1A17);

  /// The single secondary grey. 6.3:1 on ivory, 6.8:1 on white.
  static const Color textSecondary = Color(0xFF625A52);

  /// Kept for existing call sites; identical to [textSecondary] so there is
  /// only one grey in the product.
  static const Color textMuted = textSecondary;

  static const Color textOnDark = cream;

  // ── Borders ───────────────────────────────────────────────────────────────

  /// Default visible 1px border for inputs and cards.
  static const Color border = Color(0xFFDDD3C4);

  /// Gold border for highlighted cards.
  static const Color borderGold = Color(0xFFCDB58A);

  /// Stronger divider / unselected control outline.
  static const Color borderStrong = Color(0xFFC9BCA9);

  /// Idle outline for interactive controls (inputs, OTP boxes, radios,
  /// checkboxes). Meets WCAG 1.4.11 non-text contrast: 3.7:1 on white,
  /// 3.5:1 on paper, 3.2:1 on pearl.
  static const Color controlBorder = Color(0xFF8F8273);

  // ── Overlay ───────────────────────────────────────────────────────────────

  static const Color glassSurface = Color(0xF4FAF6EF);
  static const Color glassBorder = Color(0xFFE5DDD2);
  static const Color shadowSoft = Color(0x121F1A17);
  static const Color shadowMedium = Color(0x1F1F1A17);

  // ── Feedback ──────────────────────────────────────────────────────────────

  static const Color error = Color(0xFFB42318);
  static const Color errorSurface = Color(0xFFFDECEA);
  static const Color success = Color(0xFF1A6647);
  static const Color successSurface = Color(0xFFE7F3EC);

  /// Warning text/icon. 5.3:1 on pearl, 5.2:1 on ivory, 5.6:1 on its surface.
  static const Color warning = Color(0xFF7A5C1B);
  static const Color warningSurface = Color(0xFFFBF3E2);

  static const Color successFill = success;
  static const Color warningFill = warning;
  static const Color errorFill = error;

  static const Color disabledBg = Color(0xFFE6DED2);
  static const Color disabledText = Color(0xFF8A817A);

  static const Color shimmerBase = Color(0xFFEFE8DD);
  static const Color shimmerHighlight = Color(0xFFF8F3EB);

  // ── Legacy aliases — keep existing code compiling ────────────────────────

  static const Color drawerSurface = paper;
  static const Color maroon = brandBurgundy;
  static const Color maroonDeep = ink;
  static const Color maroonSoft = pearl;
  static const Color maroonMuted = textSecondary;
  static const Color obsidian = textPrimary;
  static const Color deepMahogany = ink;
  static const Color slateMist = textSecondary;
  static const Color warmIvory = paper;
  static const Color offWhite = paper;
  static const Color champagneVeil = pearl;
  static const Color pureWhite = bgWhite;
  static const Color smokeLine = border;
  static const Color antiqueGold = goldText;
  static const Color antiqueGoldPressed = goldDeep;
  static const Color blushClay = error;
  static const Color sageWhisper = success;
  static const Color vaultDusk = pearl;
  static const Color starlightGold = gold;
  static const Color moonveil = pearl;
  static const Color nebulaEdge = border;
}
