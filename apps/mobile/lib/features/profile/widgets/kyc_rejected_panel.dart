import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/kyc/kyc_rejection_copy.dart';
import '../../../core/models/kyc_status.dart';
import '../../../core/routing/app_routes.dart';
import 'kyc_step_header.dart';

/// Rejected KYC: what went wrong (mapped, never raw admin notes), when the
/// customer can resubmit, and a Resubmit CTA that restarts at PAN.
class KycRejectedPanel extends StatelessWidget {
  const KycRejectedPanel({super.key, required this.kyc, this.returnRoute});

  final KycStatusResponse kyc;
  final String? returnRoute;

  @override
  Widget build(BuildContext context) {
    final lockedUntil = kycResubmissionLockedUntil(kyc);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(CustomerCopy.kycRejectedHeadline, style: AppTypography.headingMD),
        const SizedBox(height: AppSpacing.sm),
        Text(
          kycRejectionMessage(kyc.rejectionReason),
          style: AppTypography.uiBodyMD.copyWith(color: AppColors.slateMist),
        ),
        if (lockedUntil != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            CustomerCopy.kycResubmitFrom(
              formatKycInstant(kyc.resubmissionAllowedAt!),
            ),
            style: AppTypography.uiBodySM.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        PrimaryButton(
          label: 'Resubmit',
          isFullWidth: true,
          isDisabled: lockedUntil != null,
          onTap: lockedUntil != null
              ? null
              : () => context.push(
                  AppRoutes.kycStep(
                    AppRoutes.profileKycPan,
                    returnRoute: returnRoute,
                  ),
                ),
        ),
        const SizedBox(height: AppSpacing.sm),
        GhostButton(
          label: 'Back to profile',
          onTap: () => context.go(AppRoutes.profile),
        ),
      ],
    );
  }
}
