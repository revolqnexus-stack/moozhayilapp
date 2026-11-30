import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/feedback/premium_snackbar.dart';
import '../../../core/models/product.dart';
import '../../../core/models/vault_item.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/vault_list_display.dart';
import '../providers/vault_product_ids_display.dart';
import '../providers/vault_provider.dart';
import 'goal_start_bottom_sheet.dart';

Product productWithVaultState(Product product, Set<String> vaultIds) {
  return product.copyWith(isInVault: vaultIds.contains(product.id));
}

Future<void> handleVaultSave(
  BuildContext context,
  WidgetRef ref,
  String productId,
) async {
  debugPrint('[VAULT HANDLER] handleVaultSave called for product: $productId');
  
  final ids = ref.read(displayVaultProductIdsProvider);
  final wasSaved = ids.contains(productId);
  debugPrint('[VAULT HANDLER] Product ${wasSaved ? "already" : "not"} in vault');

  if (wasSaved) {
    debugPrint('[VAULT HANDLER] Removing product from vault');
    applyOptimisticVaultToggle(ref, productId: productId, saving: false);
    try {
      await ref.read(vaultActionsProvider.notifier).removeProduct(productId);
      forgetVaultProductInCache(ref, productId);
      ref.invalidate(vaultItemsProvider);
      ref.invalidate(effectiveVaultProductIdsProvider);
      debugPrint('[VAULT HANDLER] Remove successful');
    } on ApiException catch (error) {
      debugPrint('[VAULT HANDLER] Remove failed: ${error.code}');
      revertOptimisticVaultToggle(ref, productId: productId, wasSaving: false);
      if (context.mounted) {
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    }
    return;
  }

  debugPrint('[VAULT HANDLER] Adding product to vault');
  applyOptimisticVaultToggle(ref, productId: productId, saving: true);

  final auth = ref.read(authControllerProvider).value;
  AddVaultResponse? response;
  try {
    response = await ref
        .read(vaultActionsProvider.notifier)
        .saveProduct(productId);
    debugPrint('[VAULT HANDLER] Save successful, response: ${response != null ? "received" : "null"}');
    
    ref.invalidate(vaultItemsProvider);
    ref.invalidate(effectiveVaultProductIdsProvider);
  } on ApiException catch (error) {
    debugPrint('[VAULT HANDLER] Save failed: ${error.code}');
    revertOptimisticVaultToggle(ref, productId: productId, wasSaving: true);
    if (context.mounted) {
      showPremiumSnackBar(
        context,
        CustomerErrorCopy.message(error),
        haptic: false,
      );
    }
    return;
  }

  if (!context.mounted) {
    debugPrint('[VAULT HANDLER] Context not mounted, skipping UI updates');
    return;
  }

  if (auth?.step != AuthFlowStep.signedIn) {
    debugPrint('[VAULT HANDLER] Guest mode, showing sign-in prompt');
    await showGuestVaultPrompt(
      context: context,
      onSignIn: () => context.push(
        Uri(
          path: AppRoutes.auth,
          queryParameters: {'from': GoRouterState.of(context).uri.toString()},
        ).toString(),
      ),
    );
    return;
  }

  if (response != null) {
    debugPrint('[VAULT HANDLER] Showing goal start bottom sheet');
    rememberVaultItemInCache(ref, response.vaultItem);
    await showGoalStartBottomSheet(
      context: context,
      ref: ref,
      item: response.vaultItem,
      goalSuggestion: response.goalSuggestion,
    );
    debugPrint('[VAULT HANDLER] Goal sheet dismissed');
  }
}
