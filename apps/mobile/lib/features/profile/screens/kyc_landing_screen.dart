import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/loading_shimmer.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/kyc_thresholds.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../providers/kyc_provider.dart';
import '../widgets/kyc_rejected_panel.dart';
import '../widgets/kyc_step_header.dart';

class KycLandingScreen extends ConsumerWidget {
  const KycLandingScreen({super.key, this.returnRoute});

  final String? returnRoute;

  void _leave(BuildContext context) {
    context.go(returnRoute ?? AppRoutes.profile);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(kycStatusProvider);

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppTopBar.detail(title: 'Member Verification'),
      body: status.when(
        data: (kyc) {
          if (kyc.kycStatus == 'in_review') {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) {
                context.go(
                  AppRoutes.kycStep(
                    AppRoutes.profileKycPending,
                    returnRoute: returnRoute,
                  ),
                );
              }
            });
            return const Center(child: LoadingShimmer(width: 200, height: 24));
          }

          final Widget content;
          if (isKycVerified(kyc.kycStatus)) {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('You are verified', style: AppTypography.headingMD),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your profile is ready for Schemes and higher contribution limits.',
                  style: AppTypography.uiBodyMD.copyWith(
                    color: AppColors.slateMist,
                  ),
                ),
                if (returnRoute != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Continue',
                    isFullWidth: true,
                    onTap: () => context.go(returnRoute!),
                  ),
                ],
              ],
            );
          } else if (kyc.kycStatus == 'rejected') {
            content = KycRejectedPanel(kyc: kyc, returnRoute: returnRoute);
          } else if (kyc.kycStatus == 'in_progress') {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Continue your verification',
                  style: AppTypography.headingMD,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  kyc.panVerified
                      ? CustomerCopy.kycPanVerifiedNextStep
                      : 'Pick up where you left off. Verification has two '
                            'steps: your PAN, then your nominee.',
                  style: AppTypography.uiBodyMD.copyWith(
                    color: AppColors.slateMist,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: kyc.panVerified ? 'Add nominee' : 'Continue with PAN',
                  isFullWidth: true,
                  onTap: () => context.push(
                    kycResumeRoute(kyc, returnRoute: returnRoute),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GhostButton(
                  label: 'Skip for now',
                  onTap: () => _leave(context),
                ),
              ],
            );
          } else {
            content = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Verify your identity', style: AppTypography.headingMD),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Required only when you join or contribute to a Scheme. '
                  'Shopping and checkout work without verification.',
                  style: AppTypography.uiBodyMD.copyWith(
                    color: AppColors.slateMist,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Two steps: your PAN, then your nominee with one supporting '
                  'document. ${CustomerCopy.kycPendingReviewSla(KycThresholds.estimatedReviewMinutes)}',
                  style: AppTypography.uiBodySM.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Start verification',
                  isFullWidth: true,
                  onTap: () => context.push(
                    AppRoutes.kycStep(
                      AppRoutes.profileKycPan,
                      returnRoute: returnRoute,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                GhostButton(
                  label: 'Skip for now',
                  onTap: () => _leave(context),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: SafeArea(top: false, child: content),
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
