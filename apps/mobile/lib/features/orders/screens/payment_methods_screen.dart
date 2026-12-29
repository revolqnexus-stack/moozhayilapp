import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/destructive_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/payment_method.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/payments_provider.dart';

final _upiPattern = RegExp(r'^[\w.\-]+@[\w]+$');

class PaymentMethodsScreen extends ConsumerStatefulWidget {
  const PaymentMethodsScreen({super.key});

  @override
  ConsumerState<PaymentMethodsScreen> createState() =>
      _PaymentMethodsScreenState();
}

class _PaymentMethodsScreenState extends ConsumerState<PaymentMethodsScreen> {
  final _upiController = TextEditingController();
  bool _isAdding = false;
  String? _upiError;
  final Set<String> _deleting = {};

  @override
  void dispose() {
    _upiController.dispose();
    super.dispose();
  }

  Future<void> _addUpi() async {
    if (_isAdding) return;
    final upiId = _upiController.text.trim();
    if (!_upiPattern.hasMatch(upiId)) {
      setState(
        () => _upiError = upiId.isEmpty
            ? 'Enter your UPI ID'
            : 'Enter a valid UPI ID, e.g. name@okbank',
      );
      return;
    }

    setState(() {
      _isAdding = true;
      _upiError = null;
    });
    try {
      final actions = ref.read(paymentMethodActionsProvider.notifier);
      final verified = await actions.verifyUpi(upiId);
      await actions.addUpi(upiId: upiId, displayLabel: verified.displayLabel);
      _upiController.clear();
      if (mounted) {
        showPremiumSnackBar(context, 'UPI ID saved');
      }
    } catch (error) {
      if (mounted) {
        setState(() => _upiError = CustomerErrorCopy.message(error));
      }
    } finally {
      if (mounted) {
        setState(() => _isAdding = false);
      }
    }
  }

  Future<void> _delete(PaymentMethod method) async {
    if (_deleting.contains(method.id)) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.paper,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            0,
            AppSpacing.lg,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Remove this method?', style: AppTypography.headingMD),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${method.displayLabel} will no longer be saved to your account.',
                style: AppTypography.uiBodyMD,
              ),
              const SizedBox(height: AppSpacing.lg),
              DestructiveButton(
                label: 'Remove',
                onTap: () => Navigator.of(sheetContext).pop(true),
              ),
              const SizedBox(height: AppSpacing.sm),
              SecondaryButton(
                label: 'Keep',
                isFullWidth: true,
                onTap: () => Navigator.of(sheetContext).pop(false),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deleting.add(method.id));
    try {
      await ref
          .read(paymentMethodActionsProvider.notifier)
          .removeMethod(method.id);
      if (mounted) showPremiumSnackBar(context, 'Payment method removed');
    } catch (error) {
      if (mounted) {
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    } finally {
      if (mounted) setState(() => _deleting.remove(method.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final methods = ref.watch(paymentMethodsProvider);

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Payment Methods'),
      body: auth.when(
        data: (state) {
          if (state.step != AuthFlowStep.signedIn) {
            return EmptyState(
              icon: AppIcons.paymentMethods,
              headline: 'Payment methods',
              body: 'Sign in to manage UPI and cards.',
              ctaLabel: 'Sign in',
              onCtaTap: () => context.push(
                Uri(
                  path: AppRoutes.auth,
                  queryParameters: {'from': AppRoutes.profilePaymentMethods},
                ).toString(),
              ),
            );
          }

          return methods.when(
            data: (items) => ListView(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              children: [
                Text('Saved methods', style: AppTypography.headingSM),
                const SizedBox(height: AppSpacing.sm),
                if (items.isEmpty)
                  const EmptyState(
                    icon: AppIcons.paymentMethods,
                    headline: 'No saved payment methods',
                    body: 'Add a UPI ID below to save it to your account.',
                  )
                else
                  ...items.map(
                    (method) => _MethodTile(
                      method: method,
                      deleting: _deleting.contains(method.id),
                      onDelete: () => _delete(method),
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                Text('Add UPI', style: AppTypography.headingSM),
                const SizedBox(height: AppSpacing.sm),
                AppTextInput(
                  controller: _upiController,
                  label: 'UPI ID',
                  placeholder: 'name@okbank',
                  value: _upiController.text,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  errorText: _upiError,
                  enabled: !_isAdding,
                  onSubmit: (_) => _addUpi(),
                  onChanged: (_) {
                    if (_upiError != null) setState(() => _upiError = null);
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: _isAdding ? 'Saving UPI ID' : 'Add UPI',
                  isFullWidth: true,
                  isLoading: _isAdding,
                  onTap: _addUpi,
                ),
              ],
            ),
            loading: () => const SkeletonList(),
            error: (error, _) => ErrorState(
              body: CustomerErrorCopy.message(error),
              onRetry: () => ref.invalidate(paymentMethodsProvider),
            ),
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

class _MethodTile extends StatelessWidget {
  const _MethodTile({
    required this.method,
    required this.deleting,
    required this.onDelete,
  });

  final PaymentMethod method;
  final bool deleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.xxs,
        AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  method.displayLabel,
                  style: AppTypography.uiBodyMD.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                if (method.isDefault)
                  Text(
                    'Default',
                    style: AppTypography.uiCaption.copyWith(
                      color: AppColors.goldText,
                    ),
                  ),
              ],
            ),
          ),
          if (deleting)
            const SizedBox(
              width: 48,
              height: 48,
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.brandBurgundy,
                  ),
                ),
              ),
            )
          else
            IconButton(
              tooltip: 'Remove ${method.displayLabel}',
              icon: const Icon(
                AppIcons.trash,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}
