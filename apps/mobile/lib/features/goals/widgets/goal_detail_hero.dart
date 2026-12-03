import 'package:flutter/material.dart';

import '../../../core/animations/gold_progress_ring.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/goal.dart';
import 'goal_card.dart';

/// Plan detail hero: one progress ring (no duplicate bar), status, paid/total
/// and grams accumulated.
class GoalDetailHero extends StatelessWidget {
  const GoalDetailHero({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        0,
      ),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.brandBurgundy, AppColors.burgundyDark],
        ),
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            goal.displayStatus.toUpperCase(),
            style: AppTypography.uiMicro.copyWith(color: AppColors.goldLight),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            goal.name,
            style: AppTypography.headingLG.copyWith(color: AppColors.cream),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              GoldProgressRing(
                percent: goal.percentComplete / 100.0,
                size: 76,
                strokeWidth: 5,
                trackColor: AppColors.cream.withValues(alpha: 0.18),
                progressColor: AppColors.goldLight,
                showPercentage: false,
                centerWidget: Text(
                  '${goal.percentComplete}%',
                  style: AppTypography.uiLabel.copyWith(
                    color: AppColors.cream,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.currentGramsDisplay,
                      style: AppTypography.headingMD.copyWith(
                        color: AppColors.cream,
                      ),
                    ),
                    Text(
                      'gold accumulated',
                      style: AppTypography.uiCaption.copyWith(
                        color: AppColors.cream.withValues(alpha: 0.8),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      goal.paidOfTotal,
                      style: AppTypography.uiBodySM.copyWith(
                        color: AppColors.cream,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
