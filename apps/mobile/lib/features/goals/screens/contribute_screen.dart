import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/animations/luxury_success.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/kyc/kyc_gate_coordinator.dart';
import '../../../core/models/goal.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/razorpay_service.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/indian_format.dart';
import '../providers/goal_create_provider.dart';
import '../providers/goals_provider.dart';
import '../widgets/goal_card.dart';
import '../widgets/goal_enrollment_step_header.dart';
import '../widgets/installment_ledger_section.dart' show formatLedgerDate;
import '../widgets/keyboard_aware_bottom_bar.dart';
import '../../my_gold/providers/gold_balance_provider.dart';

class ContributeScreen extends ConsumerStatefulWidget {
  const ContributeScreen({
    super.key,
    required this.goalId,
    this.firstPayment = false,
    this.lockedAmountPaise,
  });

  final String goalId;
  final bool firstPayment;

  /// Fixed amount from the route (first payment or scheduled instalment).
  final int? lockedAmountPaise;

  @override
  ConsumerState<ContributeScreen> createState() => _ContributeScreenState();
}

class _ContributeScreenState extends ConsumerState<ContributeScreen> {
  /// Chosen deposit for open-ended plans; null until the customer moves the
  /// slider.
  int? _depositPaise;
  var _submitting = false;
  late final RazorpayCheckoutGateway _razorpayCheckout;

  bool get _isFirstPayment => widget.firstPayment;

  int? get _routeLockedPaise {
    final locked = widget.lockedAmountPaise;
    return locked != null && locked > 0 ? locked : null;
  }

  @override
  void initState() {
    super.initState();
    _razorpayCheckout = RazorpayCheckout();
  }

  @override
  void dispose() {
    _razorpayCheckout.dispose();
    super.dispose();
  }

  /// The amount to charge, or null while the plan is still loading.
  ///
  /// Fixed plans always charge what the schedule says is due (from the route,
  /// else from the plan). Only open-ended plans take a chosen amount.
  int? _amountPaise(GoalDetailResponse? detail) {
    final locked = _routeLockedPaise;
    if (locked != null) return locked;
    if (detail == null) return null;
    final goal = detail.goal;
    final scheme = goal.scheme;
    if (scheme.isOpenEnded) {
      return _depositPaise ??
          goal.monthlyAmountPaise.clamp(
            scheme.minAmountPaise,
            scheme.maxAmountPaise,
          );
    }
    final next = nextPayableInstalment(detail.installments);
    return next == null ? goal.monthlyAmountPaise : instalmentAmountOwed(next);
  }

  String get _returnRoute {
    final locked = _routeLockedPaise;
    if (locked == null) {
      return AppRoutes.goalContribute.replaceFirst(':goalId', widget.goalId);
    }
    return _isFirstPayment
        ? AppRoutes.goalContributeFirstPayment(
            goalId: widget.goalId,
            amountPaise: locked,
          )
        : AppRoutes.goalContributeInstalment(
            goalId: widget.goalId,
            amountPaise: locked,
          );
  }

  Future<void> _showContributionSuccess(String amountDisplay) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.warmIvory,
      builder: (dialogContext) => LuxurySuccessOverlay(
        title: amountDisplay,
        subtitle: _isFirstPayment
            ? CustomerCopy.firstPaymentSuccessSubtitle
            : CustomerCopy.contributionMovingForward,
        onDone: () => Navigator.of(dialogContext).pop(),
      ),
    );
  }

  Future<void> _submit(int amountPaise) async {
    final allowed = await ensureKycAllowsAction(
      context: context,
      ref: ref,
      reason: KycGateReason.contribution,
      returnRoute: _returnRoute,
      contributionAmountPaise: amountPaise,
    );
    if (!allowed || !mounted) return;

    setState(() => _submitting = true);

    try {
      final result = await ref
          .read(goalsRepositoryProvider)
          .contribute(goalId: widget.goalId, amountPaise: amountPaise);

      ref.invalidate(goalDetailProvider(widget.goalId));
      ref.invalidate(goalsListProvider);
      ref.invalidate(goldBalanceProvider);

      if (!mounted) return;

      if (result.paymentRequired) {
        final keyId = result.razorpayKeyId;
        final rzpOrderId = result.razorpayOrderId;
        final sessionId = result.paymentSessionId;

        if (keyId == null || rzpOrderId == null || sessionId == null) {
          showPremiumSnackBar(
            context,
            'Payment configuration error. Please contact support.',
            haptic: false,
          );
          return;
        }

        final outcome = await ref
            .read(razorpayServiceProvider)
            .payWithOutcome(
              context: context,
              checkout: _razorpayCheckout,
              keyId: keyId,
              razorpayOrderId: rzpOrderId,
              amountPaise: result.contribution.amountPaise,
              description: _isFirstPayment
                  ? 'Scheme booking advance'
                  : 'Scheme instalment',
            );

        if (!mounted) return;
        switch (outcome) {
          case PaymentOutcome.captured:
            break;
          case PaymentOutcome.cancelled:
            return;
          case PaymentOutcome.failed:
            showPremiumSnackBar(context, PaymentCopy.failed, haptic: false);
            return;
          case PaymentOutcome.verificationPending:
            // Money may have left the account. Leave this screen so the
            // customer can't pay the same instalment twice; the webhook
            // confirms (or refunds) it and the plan page shows the result.
            ref.invalidate(goalDetailProvider(widget.goalId));
            ref.invalidate(goalsListProvider);
            showPremiumSnackBar(
              context,
              PaymentCopy.confirmingBody,
              haptic: false,
            );
            context.go(
              AppRoutes.goalDetail.replaceFirst(':goalId', widget.goalId),
            );
            return;
        }

        // Server has verified the payment: reload so the schedule shows Paid.
        ref.invalidate(goalDetailProvider(widget.goalId));
        ref.invalidate(goalsListProvider);
        ref.invalidate(goldBalanceProvider);
      }

      AppHaptics.light();
      await _showContributionSuccess(result.contribution.amountDisplay);

      if (!mounted) return;

      if (_isFirstPayment) {
        context.go(AppRoutes.myPlans);
      } else {
        Navigator.of(context).pop();
      }
    } catch (error) {
      if (!mounted) return;

      if (await handleKycApiError(
        context: context,
        ref: ref,
        error: error,
        reason: KycGateReason.contribution,
        returnRoute: _returnRoute,
      )) {
        return;
      }

      if (mounted) {
        showPremiumSnackBar(context, CustomerCopy.paymentError, haptic: false);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _firstPaymentTitle(GoldenWishSchemeType? scheme) {
    if (scheme == null) {
      return CustomerCopy.firstPaymentSecureBooking;
    }
    return scheme.isRateProtected
        ? CustomerCopy.firstPaymentSecureRate
        : CustomerCopy.firstPaymentSecureBooking;
  }

  String _amountHeading(bool openEnded, int? number, String? dueDate) {
    if (openEnded) return 'Deposit amount';
    if (number == null || dueDate == null) return 'Instalment amount';
    return 'Instalment $number \u00b7 due ${formatLedgerDate(dueDate)}';
  }

  String _amountNote(bool openEnded, GoldenWishSchemeType? scheme) {
    if (_isFirstPayment) return CustomerCopy.firstPaymentLockedAmount;
    if (openEnded && scheme != null) {
      return 'Minimum ${IndianFormat.formatInrPaise(scheme.minAmountPaise)} '
          '\u00b7 multiples of ${IndianFormat.formatInrPaise(scheme.stepPaise)}';
    }
    return 'This is the amount due on your plan schedule.';
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(goalDetailProvider(widget.goalId));
    final detail = detailAsync.value;
    final goal = detail?.goal;
    final scheme = goal?.scheme;
    final amountPaise = _amountPaise(detail);
    final openEnded =
        _routeLockedPaise == null && (scheme?.isOpenEnded ?? false);
    final next = openEnded ? null : nextPayableInstalment(detail?.installments);

    final title = _isFirstPayment
        ? 'Secure your booking'
        : openEnded
        ? 'Add a deposit'
        : 'Pay instalment';

    final Widget body;
    if (amountPaise == null) {
      body = detailAsync.hasError
          ? ErrorState(
              body: CustomerErrorCopy.message(detailAsync.error!),
              onRetry: () => ref.invalidate(goalDetailProvider(widget.goalId)),
            )
          : const SkeletonList();
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_isFirstPayment)
              GoalEnrollmentStepHeader(
                step: GoalEnrollmentStep.firstPayment,
                title: _firstPaymentTitle(scheme),
                subtitle: CustomerCopy.firstPaymentBody,
              )
            else ...[
              if (goal != null) ...[
                Text(
                  goal.name,
                  style: AppTypography.uiLabel.copyWith(
                    color: AppColors.goldText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                _amountHeading(openEnded, next?.number, next?.dueDate),
                style: AppTypography.headingMD,
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            Text(
              IndianFormat.formatInrPaise(amountPaise),
              style: AppTypography.displayLG.copyWith(
                fontSize: 36,
                fontWeight: FontWeight.w300,
                color: AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            if (openEnded && scheme != null)
              _DepositSlider(
                scheme: scheme,
                amountPaise: amountPaise,
                onChanged: (paise) => setState(() => _depositPaise = paise),
              ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _amountNote(openEnded, scheme),
              style: AppTypography.uiBodySM.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppTopBar.detail(title: title),
      bottomNavigationBar: amountPaise == null
          ? null
          : KeyboardAwareBottomBar(
              child: PrimaryButton(
                label: 'Pay ${IndianFormat.formatInrPaise(amountPaise)}',
                isFullWidth: true,
                isLoading: _submitting,
                onTap: _submitting ? null : () => _submit(amountPaise),
              ),
            ),
      body: body,
    );
  }
}

/// Slider for open-ended deposits, stepped by the scheme's own min/step/max.
class _DepositSlider extends StatelessWidget {
  const _DepositSlider({
    required this.scheme,
    required this.amountPaise,
    required this.onChanged,
  });

  final GoldenWishSchemeType scheme;
  final int amountPaise;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final min = scheme.minAmountPaise;
    final max = scheme.maxAmountPaise;
    final step = scheme.stepPaise;
    final value = amountPaise.clamp(min, max);

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        activeTrackColor: AppColors.brandBurgundy,
        inactiveTrackColor: AppColors.border,
        thumbColor: AppColors.brandBurgundy,
        overlayColor: AppColors.brandBurgundy.withValues(alpha: 0.12),
      ),
      child: Slider(
        value: value.toDouble(),
        min: min.toDouble(),
        max: max.toDouble(),
        divisions: (max - min) ~/ step,
        label: IndianFormat.formatInrPaise(value),
        semanticFormatterCallback: (v) =>
            IndianFormat.formatInrPaise(v.round()),
        onChanged: (v) {
          final steps = ((v - min) / step).round();
          onChanged((min + steps * step).clamp(min, max));
        },
      ),
    );
  }
}
