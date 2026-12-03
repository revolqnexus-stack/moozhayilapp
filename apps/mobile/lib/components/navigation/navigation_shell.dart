import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/colors.dart';
import '../../core/utils/app_haptics.dart';
import '../../features/cart/providers/cart_badge_provider.dart';
import '../../features/shop/utils/shell_route_chrome.dart';
import '../../features/shop/widgets/shop_browse_app_bar.dart';
import '../../features/vault/providers/vault_product_ids_display.dart';
import '../feedback/offline_banner.dart';
import 'bottom_tab_bar.dart';
import 'top_app_bar.dart';

/// Root shell for the four persistent tabs (Home · Shop · Schemes · Profile).
///
/// Renders [AppTopBar] + [OfflineBanner] + the current branch + the
/// [AppBottomTabBar]. There is no side drawer: the bottom nav and the header
/// (search · logo · wishlist · bag) cover all navigation.
class NavigationShell extends ConsumerWidget {
  const NavigationShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelectBranch(int branchIndex) {
    if (branchIndex != navigationShell.currentIndex) {
      AppHaptics.selection();
    }
    navigationShell.goBranch(
      branchIndex,
      initialLocation: branchIndex == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlistCount = ref.watch(displayVaultProductIdsProvider).length;
    final cartCount = ref.watch(cartBadgeCountProvider);

    final location = GoRouterState.of(context).uri.path;
    final shopBrowse = ShopBrowseRoute.tryParse(location);
    final hideBottomNav = shellHidesBottomNav(location);

    final PreferredSizeWidget appBar;
    if (!shellUsesSubRouteAppBar(location)) {
      appBar = AppTopBar.main(
        cartCount: cartCount,
        wishlistCount: wishlistCount,
      );
    } else if (shellUsesMinimalAppBar(location)) {
      appBar = AppTopBar.minimal(cartCount: cartCount);
    } else if (shopBrowse != null &&
        shopBrowse.kind != ShopBrowseKind.product) {
      appBar = ShopBrowseAppBar(route: shopBrowse);
    } else {
      appBar = AppTopBar.detail(title: shellDetailTitle(location));
    }

    return Scaffold(
      backgroundColor: AppColors.paper,
      // The body stops above the bottom nav, so tab content (and any sticky
      // bar inside it) is never hidden behind the nav or the system bar.
      extendBody: false,
      appBar: appBar,
      body: Column(
        children: [
          // Global offline indicator — shown below the top bar.
          const OfflineBanner(),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: hideBottomNav
          ? null
          : AppBottomTabBar(
              currentBranchIndex: navigationShell.currentIndex,
              onSelect: _onSelectBranch,
            ),
    );
  }
}
