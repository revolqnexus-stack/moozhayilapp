import 'package:flutter/material.dart';
import '../../../core/utils/customer_error_copy.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/feedback/loading_shimmer.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/referral.dart';
import '../../../core/routing/app_routes.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/referrals_provider.dart';

class ReferralsScreen extends ConsumerStatefulWidget {
  const ReferralsScreen({super.key});

  @override
  ConsumerState<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends ConsumerState<ReferralsScreen> {
  final _codeController = TextEditingController();
  var _code = '';
  bool _isApplying = false;
  String? _applyMessage;
  String? _applyError;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _applyCode() async {
    final code = _code.trim();
    if (code.isEmpty) {
      setState(() => _applyError = 'Enter a referral code');
      return;
    }

    setState(() {
      _isApplying = true;
      _applyMessage = null;
      _applyError = null;
    });

    try {
      final response = await ref
          .read(referralActionsProvider.notifier)
          .apply(code);
      if (!mounted) return;
      setState(() {
        _applyMessage = response.reward;
        _code = '';
      });
      _codeController.clear();
    } catch (error) {
      if (!mounted) return;
      setState(() => _applyError = CustomerErrorCopy.message(error));
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final referralCode = ref.watch(referralCodeProvider);
    final history = ref.watch(referralHistoryProvider);

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Refer & Earn'),
      body: auth.when(
        data: (state) {
          if (state.step != AuthFlowStep.signedIn) {
            return EmptyState(
              icon: AppIcons.referrals,
              headline: 'Refer friends, earn gold',
              body: 'Sign in to share your code and track referral rewards.',
              ctaLabel: 'Sign in',
              onCtaTap: () => context.push(
                Uri(
                  path: AppRoutes.auth,
                  queryParameters: {'from': AppRoutes.referrals},
                ).toString(),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            children: [
              referralCode.when(
                data: (data) => _ReferralCodeCard(data: data),
                loading: () => const LoadingShimmer(
                  width: double.infinity,
                  height: AppSpacing.x3l * 2,
                ),
                error: (error, _) => ErrorState(
                  body: CustomerErrorCopy.message(error),
                  onRetry: () => ref.invalidate(referralCodeProvider),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Have a code?', style: AppTypography.headingSM),
              const SizedBox(height: AppSpacing.md),
              AppTextInput(
                controller: _codeController,
                label: 'Referral code',
                placeholder: 'Enter referral code',
                placeholderIsExample: false,
                value: _code,
                errorText: _applyError,
                enabled: !_isApplying,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                onChanged: (value) => setState(() {
                  _code = value;
                  _applyError = null;
                }),
                onSubmit: (_) => _applyCode(),
              ),
              const SizedBox(height: AppSpacing.md),
              PrimaryButton(
                label: 'Apply code',
                isFullWidth: true,
                isLoading: _isApplying,
                onTap: _isApplying ? null : _applyCode,
              ),
              if (_applyMessage != null) ...[
                const SizedBox(height: AppSpacing.md),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _applyMessage!,
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.successFill,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text('Referral history', style: AppTypography.headingSM),
              const SizedBox(height: AppSpacing.md),
              history.when(
                data: (response) {
                  if (response.referrals.isEmpty) {
                    return const EmptyState(
                      headline: 'No referrals yet',
                      body: 'Share your code to start earning gold credit.',
                    );
                  }

                  return Column(
                    children: response.referrals
                        .map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.md,
                            ),
                            child: _ReferralHistoryCard(item: item),
                          ),
                        )
                        .toList(),
                  );
                },
                loading: () => const LoadingShimmer(
                  width: double.infinity,
                  height: AppSpacing.x3l,
                ),
                error: (error, _) => ErrorState(
                  body: CustomerErrorCopy.message(error),
                  onRetry: () => ref.invalidate(referralHistoryProvider),
                ),
              ),
            ],
          );
        },
        loading: () => const SkeletonList(),
        error: (error, _) => ErrorState(
          body: CustomerErrorCopy.message(error),
          onRetry: () => ref.invalidate(authControllerProvider),
        ),
      ),
    );
  }
}

class _ReferralCodeCard extends StatelessWidget {
  const _ReferralCodeCard({required this.data});

  final ReferralCodeResponse data;

  Future<void> _copy(BuildContext context, String text, String done) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) showPremiumSnackBar(context, done);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.champagneVeil,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.smokeLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your referral code', style: AppTypography.uiLabel),
          const SizedBox(height: AppSpacing.sm),
          Text(data.referralCode, style: AppTypography.headingLG),
          const SizedBox(height: AppSpacing.xs),
          Text(data.rewardDescription, style: AppTypography.uiBodySM),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${data.successfulReferrals} rewarded · ${data.pendingReferrals} pending',
            style: AppTypography.uiCaption,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Copy code',
                  isFullWidth: true,
                  onTap: () => _copy(context, data.referralCode, 'Code copied'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: SecondaryButton(
                  label: 'Copy link',
                  isFullWidth: true,
                  onTap: () => _copy(context, data.shareUrl, 'Link copied'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReferralHistoryCard extends StatelessWidget {
  const _ReferralHistoryCard({required this.item});

  final ReferralHistoryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.pureWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.smokeLine),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.referralCode, style: AppTypography.uiBodyMD),
                Text(_statusLabel(item.status), style: AppTypography.uiCaption),
              ],
            ),
          ),
          if (item.rewardValueDisplay != null) ...[
            const SizedBox(width: AppSpacing.sm),
            Text(item.rewardValueDisplay!, style: AppTypography.priceMD),
          ],
        ],
      ),
    );
  }
}

String _statusLabel(String status) {
  final text = status.replaceAll('_', ' ').trim();
  if (text.isEmpty) return status;
  return '${text[0].toUpperCase()}${text.substring(1).toLowerCase()}';
}
