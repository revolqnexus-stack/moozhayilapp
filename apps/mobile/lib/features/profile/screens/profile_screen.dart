import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/overlays/confirmation_bottom_sheet.dart';
import '../../../components/surfaces/menu_group.dart';
import '../../../core/constants/app_info.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/kyc_thresholds.dart';
import '../../../core/constants/legal_urls.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/shadows.dart';
import '../../../core/constants/showroom_contact.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/kyc_status.dart';
import '../../../core/models/user.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/contact_launcher.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/phone_utils.dart';
import '../../auth/providers/auth_provider.dart';
import '../../vault/providers/vault_product_ids_display.dart';
import '../providers/kyc_provider.dart';
import '../providers/profile_provider.dart';
import '../widgets/delete_account_sheet.dart';

/// Profile tab.
///
/// Renders immediately from the signed-in user held in auth state, then
/// refreshes from /user/me in the background. KYC status only decorates the
/// header chip, so a slow or failing /kyc/status can no longer blank the tab.
/// A skeleton shows while the session itself is restoring, and an error state
/// with Retry appears only when there is no user to show at all.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);

    return ColoredBox(
      color: AppColors.paper,
      child: auth.when(
        loading: () => const ProfileSkeleton(),
        error: (error, _) => Center(
          child: ErrorState(
            headline: 'We couldn\u2019t load your profile',
            body: CustomerErrorCopy.message(error),
            onRetry: () => ref.invalidate(authControllerProvider),
          ),
        ),
        data: (state) {
          if (state.step != AuthFlowStep.signedIn) {
            return Center(
              child: EmptyState(
                icon: AppIcons.person,
                headline: 'Your profile',
                body: 'Sign in to see your orders, addresses and schemes.',
                ctaLabel: 'Sign in',
                onCtaTap: () => context.push(
                  Uri(
                    path: AppRoutes.auth,
                    queryParameters: {'from': AppRoutes.profile},
                  ).toString(),
                ),
              ),
            );
          }
          return _ProfileBody(sessionUser: state.user);
        },
      ),
    );
  }
}

class _ProfileBody extends ConsumerWidget {
  const _ProfileBody({required this.sessionUser});

  final User? sessionUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileUserProvider);
    final kyc = ref.watch(kycStatusProvider);
    final wishlistCount = ref.watch(displayVaultProductIdsProvider).length;

    final user = profile.value ?? sessionUser;
    if (user == null) {
      return profile.when(
        data: (_) => const ProfileSkeleton(),
        loading: () => const ProfileSkeleton(),
        error: (error, _) => Center(
          child: ErrorState(
            headline: 'We couldn\u2019t load your profile',
            body: CustomerErrorCopy.message(error),
            onRetry: () => ref.invalidate(profileUserProvider),
          ),
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.brandBurgundy,
      onRefresh: () async {
        ref.invalidate(profileUserProvider);
        ref.invalidate(kycStatusProvider);
        await ref.read(profileUserProvider.future).catchError((_) => user);
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: [
          _ProfileHeaderCard(
            user: user,
            kyc: kyc,
            onKycTap: () => context.push(AppRoutes.profileKyc),
          ),
          const SizedBox(height: AppSpacing.lg),
          MenuGroup(
            children: [
              MenuRow(
                icon: AppIcons.orders,
                title: 'My Orders',
                subtitle: 'Track, return or exchange',
                onTap: () => context.push(AppRoutes.orders),
              ),
              MenuRow(
                icon: AppIcons.addresses,
                title: 'Saved Addresses',
                subtitle: 'Delivery addresses',
                onTap: () => context.push(AppRoutes.profileAddresses),
              ),
              MenuRow(
                icon: AppIcons.myPlans,
                title: 'My Schemes',
                subtitle: 'Savings plans and instalments',
                onTap: () => context.push(AppRoutes.myPlans),
              ),
              MenuRow(
                icon: AppIcons.heart,
                title: 'Wishlist',
                subtitle: wishlistCount == 0
                    ? 'Pieces you save appear here'
                    : '$wishlistCount saved',
                onTap: () => context.push(AppRoutes.dreamVault),
              ),
              MenuRow(
                icon: AppIcons.store,
                title: 'Store Locator',
                subtitle: 'Showrooms, hours and directions',
                onTap: () => context.push(AppRoutes.storeLocator),
              ),
              MenuRow(
                icon: AppIcons.help,
                title: 'Help & Support',
                subtitle: 'Call or WhatsApp our team',
                onTap: () => _showHelp(context),
              ),
              MenuRow(
                icon: AppIcons.terms,
                title: 'Terms & Privacy',
                onTap: () => _showLegal(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          MenuGroup(
            title: 'Account',
            children: [
              MenuRow(
                icon: AppIcons.myGold,
                title: 'My Gold',
                subtitle: 'Gold accumulated from your schemes',
                onTap: () => context.push(AppRoutes.myGold),
              ),
              MenuRow(
                icon: AppIcons.notifications,
                title: 'Notifications',
                onTap: () => context.push(AppRoutes.notifications),
              ),
              MenuRow(
                icon: AppIcons.paymentMethods,
                title: 'Payment Methods',
                onTap: () => context.push(AppRoutes.profilePaymentMethods),
              ),
              MenuRow(
                icon: AppIcons.referrals,
                title: 'Refer a friend',
                onTap: () => context.push(AppRoutes.referrals),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          MenuGroup(
            children: [
              MenuRow(
                icon: AppIcons.logout,
                title: 'Log out',
                destructive: true,
                onTap: () => _confirmLogout(context, ref),
              ),
              MenuRow(
                icon: AppIcons.trash,
                title: 'Delete account',
                subtitle: 'Close your account permanently',
                destructive: true,
                onTap: () => showDeleteAccountSheet(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Version ${AppInfo.version} (${AppInfo.buildNumber})',
            style: AppTypography.uiCaption,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    await showConfirmationSheet(
      context: context,
      title: 'Log out?',
      body: 'You can sign in again any time with your mobile number.',
      confirmLabel: 'Log out',
      cancelLabel: 'Stay signed in',
      isDestructive: true,
      onConfirm: () => ref.read(authControllerProvider.notifier).logout(),
    );
  }

  void _showHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Help & Support', style: AppTypography.headingMD),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                '${ShowroomContact.hoursLine} \u00b7 ${ShowroomContact.cityLine}',
                style: AppTypography.uiBodySM,
              ),
              const SizedBox(height: AppSpacing.md),
              MenuGroup(
                children: [
                  MenuRow(
                    icon: AppIcons.phone,
                    title: 'Call us',
                    subtitle: ShowroomContact.phoneDisplay,
                    onTap: () async {
                      final ok = await ContactLauncher.callShowroom();
                      if (!ok && sheetContext.mounted) {
                        ContactLauncher.showLaunchError(sheetContext);
                      }
                    },
                  ),
                  MenuRow(
                    icon: AppIcons.help,
                    title: 'WhatsApp',
                    subtitle: 'Usually replies within an hour',
                    onTap: () async {
                      final ok = await ContactLauncher.openWhatsApp(
                        message: 'Hello Moozhayil, I need help with ',
                      );
                      if (!ok && sheetContext.mounted) {
                        ContactLauncher.showLaunchError(sheetContext);
                      }
                    },
                  ),
                  MenuRow(
                    icon: AppIcons.store,
                    title: 'Visit a showroom',
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      context.push(AppRoutes.storeLocator);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLegal(BuildContext context) {
    Future<void> open(BuildContext sheetContext, String url) async {
      var ok = false;
      try {
        ok = await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
      } catch (_) {
        ok = false;
      }
      if (!ok && sheetContext.mounted) {
        ContactLauncher.showLaunchError(sheetContext);
      }
    }

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            0,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: MenuGroup(
            children: [
              MenuRow(
                icon: AppIcons.terms,
                title: 'Terms of Service',
                onTap: () => open(sheetContext, LegalUrls.terms),
              ),
              MenuRow(
                icon: AppIcons.shield,
                title: 'Privacy Policy',
                onTap: () => open(sheetContext, LegalUrls.privacy),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderCard extends StatelessWidget {
  const _ProfileHeaderCard({
    required this.user,
    required this.kyc,
    required this.onKycTap,
  });

  final User user;
  final AsyncValue<KycStatusResponse> kyc;
  final VoidCallback onKycTap;

  String get _initials {
    final name = user.name?.trim() ?? '';
    if (name.isEmpty) return 'M';
    final parts = name.split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final status = kyc.value?.kycStatus ?? user.kycStatus;
    final verified = isKycVerified(status);
    final chipLabel = switch (status) {
      _ when verified => 'KYC verified',
      'in_review' => 'KYC in review',
      'in_progress' => 'Finish KYC',
      'rejected' => 'KYC needs attention',
      _ => 'Complete KYC',
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
        boxShadow: const [AppShadows.sm],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.brandBurgundy,
              shape: BoxShape.circle,
            ),
            child: Text(
              _initials,
              style: AppTypography.headingMD.copyWith(color: AppColors.cream),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (user.name?.trim().isNotEmpty ?? false)
                      ? user.name!.trim()
                      : 'Moozhayil member',
                  style: AppTypography.headingMD,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  displayIndianPhone(user.phone),
                  style: AppTypography.uiBodyMD,
                ),
                const SizedBox(height: AppSpacing.xs),
                Semantics(
                  button: true,
                  label: '$chipLabel. Open verification',
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: onKycTap,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: 1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: verified
                                ? AppColors.successSurface
                                : AppColors.warningSurface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                verified ? AppIcons.shield : AppIcons.info,
                                size: 14,
                                color: verified
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              Flexible(
                                child: Text(
                                  chipLabel,
                                  style: AppTypography.uiLabel.copyWith(
                                    color: verified
                                        ? AppColors.success
                                        : AppColors.warning,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xxs),
                              Icon(
                                AppIcons.chevronRight,
                                size: 14,
                                color: verified
                                    ? AppColors.success
                                    : AppColors.warning,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
