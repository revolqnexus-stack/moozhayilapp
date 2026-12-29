import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/editorial/editorial_panel.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/product/product_thumb.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/customer_copy.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/order.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/indian_format.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/orders_provider.dart';
import '../widgets/checkout_parts.dart';

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final orders = ref.watch(ordersListProvider());

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'My Orders'),
      body: auth.when(
        data: (state) {
          if (state.step != AuthFlowStep.signedIn) {
            return EmptyState(
              icon: AppIcons.receipt,
              headline: 'No orders yet',
              body: 'Sign in to view your order history.',
              ctaLabel: 'Sign in',
              onCtaTap: () => context.push(
                Uri(
                  path: AppRoutes.auth,
                  queryParameters: {'from': AppRoutes.orders},
                ).toString(),
              ),
            );
          }

          return orders.when(
            data: (response) {
              if (response.data.isEmpty) {
                return EmptyState(
                  icon: AppIcons.receipt,
                  headline: _withoutTrailingPeriod(
                    CustomerCopy.ordersEmptyHeadline,
                  ),
                  body: CustomerCopy.ordersEmptyBody,
                  ctaLabel: 'Explore Jewellery',
                  onCtaTap: () => context.go(AppRoutes.shop),
                );
              }
              return _OrdersList(firstPage: response);
            },
            loading: () => const SkeletonList(),
            error: (error, _) => ErrorState(
              body: CustomerErrorCopy.message(error),
              onRetry: () => ref.invalidate(ordersListProvider()),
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

  static String _withoutTrailingPeriod(String text) =>
      text.endsWith('.') ? text.substring(0, text.length - 1) : text;
}

/// First page from [ordersListProvider]; later pages via the cursor the API
/// returns (`next_cursor` / `has_more`), loaded when the list nears its end.
class _OrdersList extends ConsumerStatefulWidget {
  const _OrdersList({required this.firstPage});

  final OrdersListResponse firstPage;

  @override
  ConsumerState<_OrdersList> createState() => _OrdersListState();
}

class _OrdersListState extends ConsumerState<_OrdersList> {
  final List<Order> _more = [];
  late String? _cursor = widget.firstPage.nextCursor;
  late bool _hasMore = widget.firstPage.hasMore;
  bool _loadingMore = false;
  bool _loadFailed = false;

  @override
  void didUpdateWidget(covariant _OrdersList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.firstPage, widget.firstPage)) {
      _more.clear();
      _cursor = widget.firstPage.nextCursor;
      _hasMore = widget.firstPage.hasMore;
      _loadFailed = false;
    }
  }

  Future<void> _loadMore() async {
    final cursor = _cursor;
    if (_loadingMore || !_hasMore || cursor == null) return;
    setState(() {
      _loadingMore = true;
      _loadFailed = false;
    });
    try {
      final page = await ref
          .read(ordersRepositoryProvider)
          .list(cursor: cursor);
      if (!mounted) return;
      setState(() {
        _more.addAll(page.data);
        _cursor = page.nextCursor;
        _hasMore = page.hasMore && page.nextCursor != null;
      });
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = [...widget.firstPage.data, ..._more];
    final showFooter = _hasMore || _loadFailed;

    return RefreshIndicator(
      color: AppColors.brandBurgundy,
      onRefresh: () async {
        ref.invalidate(ordersListProvider());
        await ref
            .read(ordersListProvider().future)
            .catchError((_) => widget.firstPage);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 400 && !_loadFailed) {
            _loadMore();
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          itemCount: orders.length + (showFooter ? 1 : 0),
          separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
          itemBuilder: (context, index) {
            if (index >= orders.length) {
              return _ListFooter(
                failed: _loadFailed,
                onRetry: () {
                  setState(() => _loadFailed = false);
                  _loadMore();
                },
              );
            }
            final order = orders[index];
            return _OrderCard(
              order: order,
              onTap: () => context.push('/orders/${order.id}'),
            );
          },
        ),
      ),
    );
  }
}

class _ListFooter extends StatelessWidget {
  const _ListFooter({required this.failed, required this.onRetry});

  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (!failed) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.brandBurgundy,
            ),
          ),
        ),
      );
    }
    return Center(
      child: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(
          AppIcons.refresh,
          size: 16,
          color: AppColors.brandBurgundy,
        ),
        label: Text(
          'Couldn\u2019t load more orders. Try again',
          style: AppTypography.buttonLabelSM.copyWith(
            color: AppColors.brandBurgundy,
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final first = order.items.isEmpty ? null : order.items.first;
    final orderedAt = DateTime.tryParse(order.orderedAt)?.toLocal();
    final count = order.items.fold<int>(0, (sum, i) => sum + i.quantity);

    return EditorialPanel(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (first != null) ...[
            ProductThumb(
              imageUrl: first.productImage,
              productId: first.productId,
              size: 56,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        order.orderNumber,
                        style: AppTypography.uiBodyMD.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        order.statusDisplay,
                        textAlign: TextAlign.end,
                        style: AppTypography.uiCaption.copyWith(
                          color: AppColors.goldText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                if (orderedAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Placed ${longDate(orderedAt)}',
                    style: AppTypography.uiCaption,
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                if (first != null)
                  Text(
                    first.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.productName,
                  ),
                const SizedBox(height: AppSpacing.xxs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$count item${count == 1 ? '' : 's'}',
                        style: AppTypography.uiCaption,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          IndianFormat.formatInrPaise(
                            order.totalPaise,
                            showPaise: true,
                          ),
                          maxLines: 1,
                          style: AppTypography.priceMD.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
