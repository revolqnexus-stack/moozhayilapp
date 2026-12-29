import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/progress/progress_ring.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/scheme_labels.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/goal.dart';
import '../../../core/models/installment_ledger.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/indian_format.dart';
import '../providers/goal_create_provider.dart';

/// Next unpaid row of a fixed schedule (due or overdue first), or null.
LedgerInstallment? nextPayableInstalment(InstallmentLedger? ledger) {
  if (ledger == null || ledger.openEnded) return null;
  final rows = ledger.installments;
  return rows
          .where((row) => row.status == 'overdue' || row.status == 'due')
          .firstOrNull ??
      rows.where((row) => row.status == 'partially_paid').firstOrNull ??
      rows.where((row) => row.status == 'upcoming').firstOrNull;
}

/// What is still owed on [row] (the rest of a part-paid instalment).
int instalmentAmountOwed(LedgerInstallment row) {
  final remaining = row.amountDuePaise - row.amountPaidPaise;
  return row.status == 'partially_paid' && remaining > 0
      ? remaining
      : row.amountDuePaise;
}

/// Display rules shared by the plan card and plan detail.
extension GoalDisplay on Goal {
  /// No money in yet: never "On Track".
  bool get isAwaitingFirstPayment =>
      awaitingFirstPayment ||
      ((status == 'active' || status == 'contribution_due') &&
          currentValuePaise == 0 &&
          (installmentsCompleted ?? 0) == 0);

  String get displayStatus =>
      isAwaitingFirstPayment ? 'Awaiting first payment' : statusLabel;

  bool get isPayable =>
      status != 'completed' &&
      status != 'cancelled' &&
      status != 'discontinued';

  GoldenWishSchemeType get scheme =>
      GoldenWishSchemeType.fromApiValue(schemeType);

  /// Contribute route with the right amount: the fixed advance for a new
  /// Crest/Dhanam booking, the scheduled instalment for fixed plans, or a
  /// free deposit for open-ended plans.
  String contributeRoute({int? instalmentPaise}) {
    if (scheme.isOpenEnded) return '/goals/$id/contribute';
    if (isAwaitingFirstPayment &&
        (scheme.isLumpSum || scheme.isRateProtected)) {
      return AppRoutes.goalContributeFirstPayment(
        goalId: id,
        amountPaise: monthlyAmountPaise,
      );
    }
    return AppRoutes.goalContributeInstalment(
      goalId: id,
      amountPaise: instalmentPaise ?? monthlyAmountPaise,
    );
  }

  /// "₹5,000 of ₹55,000 paid" for instalment plans, else the value saved.
  String get paidOfTotal {
    final total = installmentsTotal;
    if (total != null && total > 0) {
      final paid = (installmentsCompleted ?? 0) * monthlyAmountPaise;
      return '${IndianFormat.formatInrPaise(paid)} of '
          '${IndianFormat.formatInrPaise(total * monthlyAmountPaise)} paid';
    }
    if (targetAmountDisplay != null) {
      return '$currentValueDisplay of $targetAmountDisplay';
    }
    return '$currentValueDisplay saved';
  }
}

class GoalCard extends StatelessWidget {
  const GoalCard({super.key, required this.goal, required this.onTap});

  final Goal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final awaiting = goal.isAwaitingFirstPayment;
    final (chipBg, chipFg) = switch (goal.status) {
      _ when awaiting => (AppColors.warningSurface, AppColors.warning),
      'contribution_due' => (AppColors.warningSurface, AppColors.warning),
      'paused' ||
      'cancelled' ||
      'discontinued' => (AppColors.pearl, AppColors.textSecondary),
      'completed' => (AppColors.successSurface, AppColors.success),
      _ => (AppColors.successSurface, AppColors.success),
    };

    return Material(
      color: AppColors.bgWhite,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProgressRing(percent: goal.percentComplete, size: 64),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          SchemeLabels.customerName(goal.schemeType),
                          style: AppTypography.uiLabel.copyWith(
                            color: AppColors.goldText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          goal.name,
                          style: AppTypography.headingSM,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: chipBg,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            goal.displayStatus,
                            style: AppTypography.uiLabel.copyWith(
                              color: chipFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _Fact(label: 'Paid', value: goal.paidOfTotal),
              _Fact(label: 'Gold accumulated', value: goal.currentGramsDisplay),
              if (goal.isPayable && goal.nextContributionDate.isNotEmpty)
                _Fact(
                  label: awaiting ? 'First instalment due' : 'Next due',
                  value: goal.nextContributionDate,
                ),
              if (goal.isPayable) ...[
                const SizedBox(height: AppSpacing.sm),
                PrimaryButton(
                  label: awaiting
                      ? 'Pay first instalment'
                      : 'Pay instalment \u00b7 ${goal.monthlyAmountDisplay}',
                  isFullWidth: true,
                  onTap: () => context.push(goal.contributeRoute()),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: AppTypography.uiBodySM)),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              value,
              style: AppTypography.priceTabular.copyWith(fontSize: 13),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}

class CompletedGoalCard extends StatelessWidget {
  const CompletedGoalCard({super.key, required this.goal, required this.onTap});

  final Goal goal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.bgWhite,
      borderRadius: BorderRadius.circular(AppRadius.card),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: AppColors.successSurface,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  AppIcons.check,
                  color: AppColors.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.name,
                      style: AppTypography.headingSM,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${CustomerCopy.planCompletePrefix} \u00b7 ${goal.currentGramsDisplay}',
                      style: AppTypography.uiBodySM,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
