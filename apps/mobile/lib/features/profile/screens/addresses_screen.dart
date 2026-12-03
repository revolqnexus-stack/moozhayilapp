import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/ghost_button.dart';
import '../../../components/buttons/primary_button.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/overlays/confirmation_bottom_sheet.dart';
import '../../../components/surfaces/sticky_bottom_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/address.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/phone_utils.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/addresses_provider.dart';

/// Saved Addresses: a list of cards plus "+ Add new address".
class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    await context.push<UserAddress>(AppRoutes.addressNew);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider).value;
    final addresses = ref.watch(userAddressesProvider);

    if (auth?.step != AuthFlowStep.signedIn) {
      return Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppTopBar.detail(title: 'Saved Addresses'),
        body: Center(
          child: EmptyState(
            icon: AppIcons.addresses,
            headline: 'Save delivery addresses',
            body: 'Sign in to manage addresses for checkout.',
            ctaLabel: 'Sign in',
            onCtaTap: () => context.push(
              Uri(
                path: AppRoutes.auth,
                queryParameters: {'from': AppRoutes.profileAddresses},
              ).toString(),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Saved Addresses'),
      body: addresses.when(
        loading: () => const SkeletonList(count: 3, showThumb: false),
        error: (error, _) => Center(
          child: ErrorState(
            headline: 'We couldn\u2019t load your addresses',
            body: CustomerErrorCopy.message(error),
            onRetry: () => ref.invalidate(userAddressesProvider),
          ),
        ),
        data: (items) {
          if (items.isEmpty) {
            return Center(
              child: EmptyState(
                icon: AppIcons.addresses,
                headline: 'No saved addresses yet',
                body:
                    'Add a delivery address and it will be ready at checkout.',
                ctaLabel: '+ Add new address',
                onCtaTap: () => _add(context),
              ),
            );
          }
          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.brandBurgundy,
                  onRefresh: () async {
                    ref.invalidate(userAddressesProvider);
                    await ref
                        .read(userAddressesProvider.future)
                        .catchError((_) => items);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: items.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) => AddressCard(
                      address: items[index],
                      onEdit: () => context.push<UserAddress>(
                        AppRoutes.addressEdit(items[index].id),
                      ),
                      onDelete: () =>
                          _confirmDelete(context, ref, items[index]),
                      onSetDefault: items[index].isDefault
                          ? null
                          : () => _setDefault(context, ref, items[index]),
                    ),
                  ),
                ),
              ),
              StickyBottomBar(
                child: PrimaryButton(
                  label: '+ Add new address',
                  isFullWidth: true,
                  onTap: () => _add(context),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _setDefault(
    BuildContext context,
    WidgetRef ref,
    UserAddress address,
  ) async {
    try {
      await ref.read(addressActionsProvider.notifier).setDefault(address.id);
      if (context.mounted) {
        showPremiumSnackBar(context, 'Default address updated');
      }
    } catch (error) {
      if (context.mounted) {
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    UserAddress address,
  ) async {
    await showConfirmationSheet(
      context: context,
      title: 'Delete this address?',
      body: '${address.line1}, ${address.city} will be removed.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      isDestructive: true,
      onConfirm: () async {
        try {
          await ref
              .read(addressActionsProvider.notifier)
              .deleteAddress(address.id);
        } catch (error) {
          if (context.mounted) {
            showPremiumSnackBar(
              context,
              CustomerErrorCopy.message(error),
              haptic: false,
            );
          }
        }
      },
    );
  }
}

/// Address card: name, full address, phone, Default badge, Edit / Delete.
/// Reused by checkout ([trailing] replaces the action row there).
class AddressCard extends StatelessWidget {
  const AddressCard({
    super.key,
    required this.address,
    this.onEdit,
    this.onDelete,
    this.onSetDefault,
    this.trailing,
    this.selected = false,
    this.onTap,
  });

  final UserAddress address;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onSetDefault;
  final Widget? trailing;
  final bool selected;
  final VoidCallback? onTap;

  static String fullAddress(UserAddress a) {
    final parts = <String>[
      a.line1,
      if (a.line2 != null && a.line2!.trim().isNotEmpty) a.line2!,
      if (a.landmark != null && a.landmark!.trim().isNotEmpty)
        'Near ${a.landmark!.replaceFirst(RegExp(r'^near\s+', caseSensitive: false), '')}',
      a.city,
      if (a.district != null &&
          a.district!.trim().isNotEmpty &&
          a.district!.toLowerCase() != a.city.toLowerCase())
        a.district!,
      '${a.state} ${a.pincode}',
    ];
    return parts.join(', ');
  }

  String get _typeLabel => switch (address.addressType) {
    'work' => 'Work',
    'other' => 'Other',
    'home' => 'Home',
    _ => address.label ?? 'Address',
  };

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
            border: Border.all(
              color: selected ? AppColors.brandBurgundy : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      address.fullName,
                      style: AppTypography.uiBodyLG.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  _Badge(label: _typeLabel),
                  if (address.isDefault) ...[
                    const SizedBox(width: AppSpacing.xxs),
                    const _Badge(label: 'Default', highlighted: true),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(fullAddress(address), style: AppTypography.uiBodyMD),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                displayIndianPhone(address.phone),
                style: AppTypography.uiBodyMD.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(height: AppSpacing.sm),
                trailing!,
              ] else if (onEdit != null || onDelete != null) ...[
                const SizedBox(height: AppSpacing.xs),
                const Divider(height: 1, color: AppColors.border),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    if (onEdit != null)
                      GhostButton(
                        label: 'Edit',
                        icon: AppIcons.edit,
                        onTap: onEdit,
                      ),
                    if (onDelete != null)
                      GhostButton(
                        label: 'Delete',
                        icon: AppIcons.trash,
                        color: AppColors.error,
                        onTap: onDelete,
                      ),
                    const Spacer(),
                    if (onSetDefault != null)
                      GhostButton(
                        label: 'Set as default',
                        color: AppColors.textSecondary,
                        onTap: onSetDefault,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, this.highlighted = false});

  final String label;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: highlighted ? AppColors.successSurface : AppColors.pearl,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        style: AppTypography.uiLabel.copyWith(
          color: highlighted ? AppColors.success : AppColors.textSecondary,
        ),
      ),
    );
  }
}
