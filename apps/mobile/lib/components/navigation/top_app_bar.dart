import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/animations/animated_badge.dart';
import '../../core/animations/bag_animation_targets.dart';
import '../../core/animations/premium_pressable.dart';
import '../../core/utils/app_haptics.dart';
import '../../core/constants/colors.dart';
import '../../core/constants/iconography.dart';
import '../../core/constants/spacing.dart';
import '../../core/constants/typography.dart';
import '../../core/routing/app_routes.dart';
import '../brand/brand_lockup.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'heart_icon.dart';

/// The global top app bar for all main screens.
/// Source: 02-design-system.md § Navigation System — Top App Bar
/// Source: 03-component-library.md § TopAppBar
///
/// Variants:
///   [AppTopBar.main]    — search (left) · logo (centre) · wishlist + bag (right).
///   [AppTopBar.detail]  — back arrow + title + optional actions.
///   [AppTopBar.minimal] — back arrow only, no title.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar._({
    required this.variant,
    this.title,
    this.cartCount = 0,
    this.wishlistCount = 0,
    this.actions = const [],
  });

  /// Main shell variant: search · centred logo · wishlist + bag.
  factory AppTopBar.main({int cartCount = 0, int wishlistCount = 0}) {
    return AppTopBar._(
      variant: _AppTopBarVariant.main,
      cartCount: cartCount,
      wishlistCount: wishlistCount,
    );
  }

  /// Detail variant: back arrow + title + optional action icons.
  factory AppTopBar.detail({
    required String title,
    List<Widget> actions = const [],
  }) {
    return AppTopBar._(
      variant: _AppTopBarVariant.detail,
      title: title,
      actions: actions,
    );
  }

  /// Minimal variant: back + bag (product detail — enables fly-to-bag motion).
  factory AppTopBar.minimal({int cartCount = 0}) {
    return AppTopBar._(
      variant: _AppTopBarVariant.minimal,
      cartCount: cartCount,
    );
  }

  // ignore: library_private_types_in_public_api
  final _AppTopBarVariant variant;
  final String? title;
  final int cartCount;

  /// Saved pieces count. The heart shows this number, or nothing at zero.
  final int wishlistCount;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppSpacing.topBarHeight);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.topBarHeight + MediaQuery.of(context).padding.top,
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: SizedBox(
        height: AppSpacing.topBarHeight,
        child: switch (variant) {
          _AppTopBarVariant.main => _buildMain(context),
          _AppTopBarVariant.detail => _buildDetail(context),
          _AppTopBarVariant.minimal => _buildMinimal(context),
        },
      ),
    );
  }

  /// Pops when there is a route to return to; otherwise (deep link, or a
  /// screen opened with `go`) falls back to Home so the button never no-ops.
  static void _goBack(BuildContext context) {
    if (context.canPop()) {
      // maybePop respects PopScope (e.g. checkout while an order is placing).
      Navigator.of(context).maybePop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Widget _buildMain(BuildContext context) {
    // Equal-width side slots keep the logo optically centred.
    const sideWidth = 96.0;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          SizedBox(
            width: sideWidth,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _IconButton(
                icon: AppIcons.search,
                onPressed: () => context.push('${AppRoutes.shop}/search'),
                semanticLabel: 'Search',
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Semantics(
                button: true,
                label: 'Moozhayil, go to Home',
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: () => context.go(AppRoutes.home),
                  child: const BrandLockup(),
                ),
              ),
            ),
          ),
          SizedBox(
            width: sideWidth,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _WishlistIconButton(
                  count: wishlistCount,
                  onPressed: () => context.push(AppRoutes.dreamVault),
                ),
                _CartIconButton(
                  count: cartCount,
                  onPressed: () => context.push(AppRoutes.cart),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetail(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          _IconButton(
            icon: AppIcons.back,
            onPressed: () => _goBack(context),
            semanticLabel: 'Go back',
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                title ?? '',
                style: AppTypography.headingSM.copyWith(
                  color: AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          ...actions,
        ],
      ),
    );
  }

  Widget _buildMinimal(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        children: [
          _IconButton(
            icon: AppIcons.back,
            onPressed: () => _goBack(context),
            semanticLabel: 'Go back',
          ),
          const Spacer(),
          _CartIconButton(
            key: BagAnimationTargets.cartIconKey,
            count: cartCount,
            onPressed: () => context.push(AppRoutes.cart),
          ),
        ],
      ),
    );
  }
}

// ── Private helpers ────────────────────────────────────────────────────────

enum _AppTopBarVariant { main, detail, minimal }

/// 48×48 tap target icon button (near-black icon on ivory).
class _IconButton extends StatelessWidget {
  const _IconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return PremiumPressable(
      onTap: onPressed,
      scaleEnd: 0.92,
      semanticLabel: semanticLabel,
      child: SizedBox(
        width: 48,
        height: 48,
        child: Center(
          child: AppIcon(
            icon,
            size: AppIconography.sizeNavUtility,
            color: AppIconography.navUtility,
          ),
        ),
      ),
    );
  }
}

/// Count badge: maroon disc, ivory digits; renders nothing at zero.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return AnimatedBadge(
      count: count,
      accentColor: AppColors.brandBurgundy,
      textColor: AppColors.cream,
    );
  }
}

class _WishlistIconButton extends StatelessWidget {
  const _WishlistIconButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: count > 0 ? 'Wishlist, $count saved' : 'Wishlist',
      child: PremiumPressable(
        onTap: onPressed,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              const HeartIcon(
                color: AppIconography.navUtility,
                size: AppIconography.sizeNavUtility,
                strokeWidth: 1.6,
              ),
              if (count > 0)
                Positioned(top: 4, right: 2, child: _CountBadge(count: count)),
            ],
          ),
        ),
      ),
    );
  }
}

class _CartIconButton extends StatelessWidget {
  const _CartIconButton({
    super.key,
    required this.count,
    required this.onPressed,
  });

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: count > 0 ? 'Bag, $count items' : 'Bag',
      child: PremiumPressable(
        onTap: () {
          AppHaptics.light();
          onPressed();
        },
        scaleEnd: 0.88,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              const AppIcon(
                AppIcons.bag,
                size: AppIconography.sizeNavUtility,
                color: AppIconography.navUtility,
              ),
              if (count > 0)
                Positioned(top: 4, right: 2, child: _CountBadge(count: count)),
            ],
          ),
        ),
      ),
    );
  }
}
