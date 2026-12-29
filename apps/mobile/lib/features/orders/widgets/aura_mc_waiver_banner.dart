import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/icons/app_icons.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/goal.dart';
import '../../goals/providers/goals_provider.dart';
import 'checkout_parts.dart';

/// Shows when the customer has an active Aura making-charge waiver and
/// is paying with gold balance at checkout.
class AuraMcWaiverBanner extends ConsumerWidget {
  const AuraMcWaiverBanner({super.key, required this.usingGoldBalance});

  final bool usingGoldBalance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!usingGoldBalance) {
      return const SizedBox.shrink();
    }

    final goals = ref.watch(goalsListProvider());
    return goals.maybeWhen(
      data: (response) {
        Goal? activePlan;
        Goal? eligiblePlan;
        for (final goal in response.goals) {
          if (goal.mcWaiverActive) {
            activePlan = goal;
            break;
          }
          if (goal.mcWaiverEligible) {
            eligiblePlan = goal;
          }
        }

        if (activePlan != null) {
          final plan = activePlan;
          return _InfoCard(
            tone: _BannerTone.active,
            title: 'Aura Plan making-charge benefit active',
            body:
                'Aura Plan only: 0% making charges up to ${plan.mcWaiverMaxPct ?? 20}% of gold value '
                'when paying with My Gold. Savings appear in your order total.',
          );
        }

        if (eligiblePlan != null) {
          final plan = eligiblePlan;
          return _InfoCard(
            tone: _BannerTone.pending,
            title: 'Aura Plan making-charge benefit earned',
            body:
                'Aura Plan only: your ${plan.name} plan qualifies for 0% making charges up to '
                '${plan.mcWaiverMaxPct ?? 20}% of gold value. ${_windowCopy(plan)}',
          );
        }

        return const SizedBox.shrink();
      },
      orElse: () => const SizedBox.shrink(),
    );
  }

  static String _windowCopy(Goal plan) {
    final start = DateTime.tryParse(plan.redemptionWindowStart ?? '');
    final end = DateTime.tryParse(plan.redemptionWindowEnd ?? '');
    if (start == null || end == null) {
      return 'Use My Gold at checkout during your plan\u2019s redemption window.';
    }
    return 'Use My Gold at checkout in your redemption window, '
        '${longDate(start.toLocal())}\u2013${longDate(end.toLocal())}.';
  }
}

enum _BannerTone { active, pending }

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.tone,
    required this.title,
    required this.body,
  });

  final _BannerTone tone;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final isActive = tone == _BannerTone.active;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isActive ? AppColors.pearl : AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(
          color: isActive ? AppColors.borderGold : AppColors.border,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isActive ? AppIcons.shield : AppIcons.info,
            color: isActive ? AppColors.goldText : AppColors.brandBurgundy,
            size: 22,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.headingSM),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  body,
                  style: AppTypography.uiBodySM.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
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
