import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../components/buttons/destructive_button.dart';
import '../../../components/buttons/ghost_button.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/surfaces/menu_group.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/showroom_contact.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/utils/contact_launcher.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../providers/account_deletion_provider.dart';

const _confirmWord = 'DELETE';

/// Explains what deleting the account means and requires typing DELETE.
Future<void> showDeleteAccountSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.pureWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.bottomSheet),
      ),
    ),
    builder: (_) => const DeleteAccountSheet(),
  );
}

class DeleteAccountSheet extends ConsumerStatefulWidget {
  const DeleteAccountSheet({super.key});

  @override
  ConsumerState<DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends ConsumerState<DeleteAccountSheet> {
  var _typed = '';
  var _deleting = false;
  String? _error;

  bool get _confirmed => _typed.trim().toUpperCase() == _confirmWord;

  Future<void> _delete() async {
    if (!_confirmed || _deleting) return;
    setState(() {
      _deleting = true;
      _error = null;
    });

    final repository = ref.read(accountDeletionRepositoryProvider);
    try {
      await repository.deleteAccount();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _error = CustomerErrorCopy.message(error);
      });
      return;
    }

    if (!mounted) return;
    // The root messenger outlives this sheet and the route change to sign-in.
    showPremiumSnackBar(
      context,
      CustomerCopy.deleteAccountDone,
      duration: const Duration(seconds: 5),
      haptic: false,
    );
    Navigator.of(context).pop();
    await repository.signOutLocally();
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        child: SingleChildScrollView(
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
              Text(
                CustomerCopy.deleteAccountTitle,
                style: AppTypography.headingMD,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                CustomerCopy.deleteAccountBody,
                style: AppTypography.uiBodySM.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warningSurface,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                  CustomerCopy.deleteAccountSettleFirst,
                  style: AppTypography.uiBodySM.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              MenuGroup(
                children: [
                  MenuRow(
                    icon: AppIcons.phone,
                    title: 'Call ${ShowroomContact.name}',
                    subtitle:
                        '${ShowroomContact.phoneDisplay} \u00b7 ${ShowroomContact.hoursLine}',
                    onTap: () async {
                      final ok = await ContactLauncher.callShowroom();
                      if (!ok && context.mounted) {
                        ContactLauncher.showLaunchError(context);
                      }
                    },
                  ),
                  MenuRow(
                    icon: AppIcons.help,
                    title: 'WhatsApp us',
                    subtitle: ShowroomContact.cityLine,
                    onTap: () async {
                      final ok = await ContactLauncher.openWhatsApp(
                        message:
                            'Hello Moozhayil, I would like to settle my '
                            'account before deleting it.',
                      );
                      if (!ok && context.mounted) {
                        ContactLauncher.showLaunchError(context);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextInput(
                label: CustomerCopy.deleteAccountConfirmHint,
                placeholder: _confirmWord,
                value: _typed,
                enabled: !_deleting,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                onChanged: (value) => setState(() {
                  _typed = value;
                  _error = null;
                }),
                onSubmit: (_) => _delete(),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              // DestructiveButton has no disabled look of its own.
              AnimatedOpacity(
                opacity: _confirmed || _deleting ? 1 : 0.4,
                duration: const Duration(milliseconds: 150),
                child: DestructiveButton(
                  label: 'Delete my account',
                  isLoading: _deleting,
                  onTap: _confirmed ? _delete : null,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              GhostButton(
                label: 'Keep my account',
                isDisabled: _deleting,
                onTap: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
