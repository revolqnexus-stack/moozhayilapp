import 'package:flutter/material.dart';

import '../../../core/constants/colors.dart';
import '../../../core/utils/indian_format.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../providers/goal_create_provider.dart';

enum GoalEnrollmentStep { moment, piece, amount, payment, firstPayment }

class GoalEnrollmentStepHeader extends StatelessWidget {
  const GoalEnrollmentStepHeader({
    super.key,
    required this.step,
    required this.title,
    this.subtitle,
  });

  final GoalEnrollmentStep step;
  final String title;
  final String? subtitle;

  int get _stepIndex => switch (step) {
    GoalEnrollmentStep.moment => 1,
    GoalEnrollmentStep.piece => 2,
    GoalEnrollmentStep.amount => 3,
    GoalEnrollmentStep.payment => 4,
    GoalEnrollmentStep.firstPayment => 2,
  };

  int get _totalSteps => step == GoalEnrollmentStep.firstPayment ? 2 : 4;

  @override
  Widget build(BuildContext context) {
    return StepProgressHeader(
      stepIndex: _stepIndex,
      totalSteps: _totalSteps,
      title: title,
      subtitle: subtitle,
    );
  }
}

/// "STEP 1 OF 2 · PAN" eyebrow, segmented progress line, title and subtitle.
/// Shared by Scheme enrolment and KYC so multi-step flows look the same.
class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    super.key,
    required this.stepIndex,
    required this.totalSteps,
    required this.title,
    this.stepName,
    this.subtitle,
  });

  /// 1-based.
  final int stepIndex;
  final int totalSteps;
  final String title;

  /// Optional name appended to the eyebrow, e.g. "PAN".
  final String? stepName;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final eyebrow = stepName == null
        ? 'Step $stepIndex of $totalSteps'
        : 'Step $stepIndex of $totalSteps · $stepName';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: eyebrow,
          excludeSemantics: true,
          child: Text(
            eyebrow.toUpperCase(),
            style: AppTypography.uiMicro.copyWith(
              color: AppColors.goldText,
              letterSpacing: 9 * 0.24,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: List.generate(totalSteps, (index) {
            final filled = index < stepIndex;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == totalSteps - 1 ? 0 : AppSpacing.xxs,
                ),
                child: Container(
                  height: 2,
                  color: filled
                      ? AppColors.brandBurgundy
                      : AppColors.border.withValues(alpha: 0.8),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(title, style: AppTypography.headingMD),
        if (subtitle != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle!,
            style: AppTypography.uiBodySM.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

String goalPaymentSummary({
  required int amountPaise,
  required int durationMonths,
  required GoldenWishSchemeType scheme,
}) {
  final amount = IndianFormat.formatInrPaise(amountPaise);
  return switch (scheme) {
    GoldenWishSchemeType.aura =>
      '$amount/month · $durationMonths instalments · pay from Contribute after you enrol',
    GoldenWishSchemeType.crest =>
      '$amount advance · next step secures your locked gold weight',
    GoldenWishSchemeType.dhanam =>
      '$amount booking · next step secures your protected rate',
    GoldenWishSchemeType.goldNidhi =>
      'From $amount per deposit · pay anytime from Contribute',
  };
}
