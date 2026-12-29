import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/surfaces/sticky_bottom_bar.dart';
import '../../../core/animations/kyc_verified_seal.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/kyc_thresholds.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../providers/kyc_provider.dart';
import '../widgets/kyc_rejected_panel.dart';

class KycPendingScreen extends ConsumerWidget {
  const KycPendingScreen({super.key, this.returnRoute});

  final String? returnRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(kycStatusProvider);
    final kyc = status.value;
    final verified = kyc != null && isKycVerified(kyc.kycStatus);
    final rejected = kyc?.kycStatus == 'rejected';

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppTopBar.detail(
        title: verified
            ? 'Verification complete'
            : rejected
            ? 'Verification'
            : 'Verification pending',
      ),
      bottomNavigationBar: kyc == null || rejected
          ? null
          : StickyBottomBar(
              child: PrimaryButton(
                label: verified && returnRoute != null
                    ? 'Continue'
                    : 'Back to profile',
                isFullWidth: true,
                // While in review the gated action would only block again,
                // so the return route is used once verification is done.
                onTap: () => context.go(
                  verified && returnRoute != null
                      ? returnRoute!
                      : AppRoutes.profile,
                ),
              ),
            ),
      body: status.when(
        data: (kyc) {
          if (kyc.kycStatus == 'rejected') {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: SafeArea(
                top: false,
                child: KycRejectedPanel(kyc: kyc, returnRoute: returnRoute),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (verified) ...[
                  const Center(child: KycVerifiedSeal(size: 120)),
                  const SizedBox(height: AppSpacing.lg),
                ],
                Text(
                  verified
                      ? 'Verification complete'
                      : 'We are reviewing your details',
                  style: AppTypography.headingMD,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  verified
                      ? 'You are now a verified member.'
                      : CustomerCopy.kycPendingReviewSla(
                          KycThresholds.estimatedReviewMinutes,
                        ),
                  style: AppTypography.uiBodyMD.copyWith(
                    color: AppColors.slateMist,
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const SkeletonList(),
        error: (error, _) => ErrorState(
          body: CustomerErrorCopy.message(error),
          onRetry: () => ref.invalidate(kycStatusProvider),
        ),
      ),
    );
  }
}
