import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/inputs/select_pill_row.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/text_normalise.dart';
import '../providers/goal_create_provider.dart';
import '../widgets/goal_enrollment_step_header.dart';
import '../widgets/keyboard_aware_bottom_bar.dart';

class MomentScreen extends ConsumerWidget {
  const MomentScreen({super.key});

  static const _types = [
    (value: 'wedding', label: 'Wedding'),
    (value: 'investment', label: 'Investment'),
    (value: 'festival', label: 'Festival'),
    (value: 'gift', label: 'Gift'),
    (value: 'family', label: 'Family'),
    (value: 'other', label: 'Other'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(goalCreateDraftStoreProvider);
    final scheme = draft.schemeType;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Start ${scheme.displayName}'),
      bottomNavigationBar: KeyboardAwareBottomBar(
        child: PrimaryButton(
          label: 'Continue',
          isFullWidth: true,
          isDisabled: _nameError(draft.name) != null,
          onTap: () {
            final notifier = ref.read(goalCreateDraftStoreProvider.notifier);
            if (draft.name.trim().isEmpty) {
              notifier.setName(autoPlanName(scheme.displayName));
            } else {
              notifier.setName(
                draft.name.trim().replaceAll(RegExp(r'\s+'), ' '),
              );
            }
            context.push(AppRoutes.goalsCreatePiece);
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GoalEnrollmentStepHeader(
              step: GoalEnrollmentStep.moment,
              title: 'What are you saving for?',
              subtitle: 'Choose a moment and name your plan.',
            ),
            const SizedBox(height: AppSpacing.lg),
            SelectPillRow(
              options: _types,
              selected: draft.goalType,
              onSelected: (value) => ref
                  .read(goalCreateDraftStoreProvider.notifier)
                  .setGoalType(value),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextInput(
              label: 'Plan name',
              optional: true,
              errorText: _nameError(draft.name),
              helperText:
                  'Leave blank and we\u2019ll call it \u201c${autoPlanName(scheme.displayName)}\u201d',
              textCapitalization: TextCapitalization.sentences,
              placeholder: switch (scheme) {
                GoldenWishSchemeType.aura => 'Anu\'s Wedding Bangles',
                GoldenWishSchemeType.crest => 'Wedding Advance',
                GoldenWishSchemeType.dhanam => 'Festival Booking',
                GoldenWishSchemeType.goldNidhi => 'Family Gold Fund',
              },
              value: draft.name,
              onChanged: (value) => ref
                  .read(goalCreateDraftStoreProvider.notifier)
                  .setName(value),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Aura Plan · Dec 2026" — used when the customer leaves the name blank.
String autoPlanName(String schemeName, [DateTime? when]) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final d = when ?? DateTime.now();
  return '$schemeName \u00b7 ${months[d.month - 1]} ${d.year}';
}

/// Blank is fine (auto-named); otherwise needs a real name, not "hj".
String? _nameError(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) return null;
  if (!TextNormalise.looksLikeRealName(trimmed)) {
    return 'Use at least 3 letters, e.g. \u201cAnu\u2019s wedding bangles\u201d';
  }
  return null;
}
