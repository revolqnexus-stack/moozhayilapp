import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/icons/app_icons.dart';
import '../../../components/product/product_thumb.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/legal_urls.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/cart.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/indian_format.dart';

/// Bag → Address → Payment.
class CheckoutSteps extends StatelessWidget {
  const CheckoutSteps({super.key, required this.current});

  /// 0 = Bag, 1 = Address, 2 = Payment.
  final int current;

  @override
  Widget build(BuildContext context) {
    const labels = ['Bag', 'Address', 'Payment'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: AnimatedContainer(
                duration: AppMotion.normal,
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                color: i <= current
                    ? AppColors.brandBurgundy
                    : AppColors.border,
              ),
            ),
          _Step(
            index: i,
            label: labels[i],
            done: i < current,
            active: i == current,
          ),
        ],
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.index,
    required this.label,
    required this.done,
    required this.active,
  });

  final int index;
  final String label;
  final bool done;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final on = done || active;
    return Semantics(
      label:
          '$label step${done
              ? ', complete'
              : active
              ? ', current'
              : ''}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: AppMotion.normal,
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? AppColors.brandBurgundy : AppColors.bgWhite,
              shape: BoxShape.circle,
              border: Border.all(
                color: on ? AppColors.brandBurgundy : AppColors.borderStrong,
              ),
            ),
            child: done
                ? const Icon(AppIcons.check, size: 14, color: AppColors.cream)
                : Text(
                    '${index + 1}',
                    style: AppTypography.uiLabel.copyWith(
                      color: on ? AppColors.cream : AppColors.textSecondary,
                    ),
                  ),
          ),
          const SizedBox(width: AppSpacing.xxs + 2),
          Text(
            label,
            style: AppTypography.uiLabel.copyWith(
              color: on ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Titled white section card.
class CheckoutSection extends StatelessWidget {
  const CheckoutSection({
    super.key,
    required this.title,
    required this.child,
    this.action,
  });

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppTypography.headingSM)),
            ?action,
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        child,
      ],
    );
  }
}

/// One line of the order summary: photo, name, purity · weight, hallmark.
class CheckoutLine extends StatelessWidget {
  const CheckoutLine({super.key, required this.item});

  final CartLineItem item;

  @override
  Widget build(BuildContext context) {
    final p = item.product;
    final huid = p.hallmarkNumber;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ProductThumb(imageUrl: p.primaryImage, productId: p.id, size: 64),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: AppTypography.productName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${p.purityDisplay} \u00b7 ${p.weightDisplay}'
                  '${item.quantity > 1 ? ' \u00b7 Qty ${item.quantity}' : ''}',
                  style: AppTypography.uiBodySM,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    const Icon(
                      AppIcons.award,
                      size: 14,
                      color: AppColors.goldText,
                    ),
                    const SizedBox(width: AppSpacing.xxs),
                    Flexible(
                      child: Text(
                        huid == null || huid.isEmpty
                            ? 'BIS hallmarked \u00b7 HUID on invoice'
                            : 'BIS hallmarked \u00b7 HUID $huid',
                        style: AppTypography.uiCaption.copyWith(
                          color: AppColors.goldText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            IndianFormat.formatInrPaise(p.price.totalPaise * item.quantity),
            style: AppTypography.priceTabular,
          ),
        ],
      ),
    );
  }
}

/// Selectable payment option card.
class PaymentOptionCard extends StatelessWidget {
  const PaymentOptionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.badges = const [],
    this.disabledReason,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final List<String> badges;
  final bool selected;
  final VoidCallback onTap;

  /// When set, the card is disabled and this note explains why.
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final disabled = disabledReason != null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: title,
      // No Opacity here: the reason text must keep full contrast. Only the
      // icon tile and radio go grey when disabled.
      child: Material(
        color: selected ? AppColors.ivory : AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: disabled
              ? null
              : () {
                  AppHaptics.selection();
                  onTap();
                },
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: selected ? AppColors.brandBurgundy : AppColors.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: disabled ? AppColors.disabledBg : AppColors.pearl,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    icon,
                    size: 20,
                    color: disabled
                        ? AppColors.disabledText
                        : AppColors.brandBurgundy,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.uiBodyLG.copyWith(
                          color: disabled
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null)
                        Text(subtitle!, style: AppTypography.uiBodySM),
                      if (badges.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xxs,
                          runSpacing: AppSpacing.xxs,
                          children: [for (final b in badges) _AppBadge(b)],
                        ),
                      ],
                      if (disabledReason != null) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          disabledReason!,
                          style: AppTypography.uiCaption.copyWith(
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                _Radio(selected: selected, disabled: disabled),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppBadge extends StatelessWidget {
  const _AppBadge(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (name) {
      'GPay' => (const Color(0xFFE8F0FE), const Color(0xFF1A56C4)),
      'PhonePe' => (const Color(0xFFF1E8FB), const Color(0xFF5F259F)),
      'Paytm' => (const Color(0xFFE6F6FD), const Color(0xFF00579E)),
      _ => (AppColors.pearl, AppColors.textPrimary),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        name,
        style: AppTypography.uiLabel.copyWith(
          color: fg,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.selected, this.disabled = false});

  final bool selected;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: AppMotion.fast,
      width: 20,
      height: 20,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: disabled ? AppColors.disabledBg : null,
        border: Border.all(
          color: disabled
              ? AppColors.disabledText
              : selected
              ? AppColors.brandBurgundy
              : AppColors.borderStrong,
          width: selected ? 6 : 1.5,
        ),
      ),
    );
  }
}

/// Opens the exchange & returns policy. There is no separate returns page
/// yet, so this opens Terms (which covers exchange and returns).
Future<void> openReturnsPolicy() => openLegalUrl(LegalUrls.terms);

Future<void> openLegalUrl(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);

/// BIS Hallmarked · Insured delivery · Easy exchange · Secure payment.
/// "Easy exchange" opens the exchange & returns policy.
class TrustRow extends StatelessWidget {
  const TrustRow({super.key});

  @override
  Widget build(BuildContext context) {
    const items = [
      (AppIcons.award, 'BIS\nHallmarked', false),
      (AppIcons.truck, 'Insured\ndelivery', false),
      (AppIcons.refresh, 'Easy\nexchange', true),
      (AppIcons.lock, 'Secure\npayment', false),
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.pearl,
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (icon, label, opensPolicy) in items)
            Expanded(
              child: TrustItem(
                icon: icon,
                label: label,
                onTap: opensPolicy ? openReturnsPolicy : null,
                semanticsHint: opensPolicy
                    ? 'Opens exchange and returns policy'
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

/// One icon + caption assurance. Tappable (underlined) when [onTap] is set.
class TrustItem extends StatelessWidget {
  const TrustItem({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.semanticsHint,
    this.iconSize = 22,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? semanticsHint;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.xs,
        horizontal: AppSpacing.xxs,
      ),
      child: Column(
        children: [
          Icon(icon, size: iconSize, color: AppColors.goldText),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.uiCaption.copyWith(
              color: AppColors.textPrimary,
              decoration: onTap != null ? TextDecoration.underline : null,
              decorationColor: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return content;
    return Semantics(
      button: true,
      hint: semanticsHint,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: content,
        ),
      ),
    );
  }
}

/// "By placing this order you agree to our Terms and Exchange & returns
/// policy." with both names tappable.
class CheckoutPolicyNote extends StatefulWidget {
  const CheckoutPolicyNote({super.key});

  @override
  State<CheckoutPolicyNote> createState() => _CheckoutPolicyNoteState();
}

class _CheckoutPolicyNoteState extends State<CheckoutPolicyNote> {
  late final TapGestureRecognizer _terms = TapGestureRecognizer()
    ..onTap = () => openLegalUrl(LegalUrls.terms);
  late final TapGestureRecognizer _returns = TapGestureRecognizer()
    ..onTap = openReturnsPolicy;

  @override
  void dispose() {
    _terms.dispose();
    _returns.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final link = AppTypography.uiCaption.copyWith(
      color: AppColors.brandBurgundy,
      fontWeight: FontWeight.w500,
      decoration: TextDecoration.underline,
      decorationColor: AppColors.brandBurgundy,
    );
    return Text.rich(
      TextSpan(
        text: 'By placing this order you agree to our ',
        children: [
          TextSpan(text: 'Terms', style: link, recognizer: _terms),
          const TextSpan(text: ' and '),
          TextSpan(
            text: 'Exchange & returns policy',
            style: link,
            recognizer: _returns,
          ),
          const TextSpan(text: '.'),
        ],
      ),
      style: AppTypography.uiCaption.copyWith(color: AppColors.textSecondary),
    );
  }
}

/// Date like "12 Dec 2026" (no intl dependency).
String longDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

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

/// Short date like "Fri, 12 Dec" (no intl dependency).
String shortDeliveryDate(DateTime date) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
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
  return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]}';
}
