import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/editorial/editorial_panel.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../core/animations/staggered_list_item.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/notification.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/time/ist_format.dart';
import '../../../core/time/server_clock_provider.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/notifications_provider.dart';

/// "Just now", "5 min ago", "3 h ago", "Yesterday", "4 days ago", "12 Mar".
String notificationRelativeTime(String createdAtIso, DateTime nowUtc) {
  final created = DateTime.tryParse(createdAtIso)?.toUtc();
  if (created == null) return '';
  final diff = nowUtc.difference(created);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
  if (diff.inHours < 24) return '${diff.inHours} h ago';

  final today = IstFormat.toIstWallClock(nowUtc);
  final day = IstFormat.toIstWallClock(created);
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(day.year, day.month, day.day)).inDays;
  if (days <= 1) return 'Yesterday';
  if (days < 7) return '$days days ago';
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
  final label = '${day.day} ${months[day.month - 1]}';
  return day.year == today.year ? label : '$label ${day.year}';
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  /// Pages loaded after the first one, plus the cursor for the next page.
  final _older = <AppNotification>[];
  NotificationsListResponse? _firstPage;
  String? _nextCursor;
  bool _hasMore = false;
  bool _loadingMore = false;

  void _syncFirstPage(NotificationsListResponse page) {
    if (identical(page, _firstPage)) return;
    // A fresh first page (refresh, mark read) resets pagination.
    _firstPage = page;
    _older.clear();
    _nextCursor = page.nextCursor;
    _hasMore = page.hasMore && page.nextCursor != null;
  }

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    if (_loadingMore || cursor == null) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(notificationsRepositoryProvider)
          .list(cursor: cursor);
      if (!mounted) return;
      setState(() {
        final seen = {
          ...?_firstPage?.data.map((n) => n.id),
          ..._older.map((n) => n.id),
        };
        _older.addAll(page.data.where((n) => !seen.contains(n.id)));
        _nextCursor = page.nextCursor;
        _hasMore = page.hasMore && page.nextCursor != null;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      showPremiumSnackBar(
        context,
        'Couldn\u2019t load older notifications. Please try again.',
        haptic: false,
      );
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(notificationActionsProvider.notifier).markAllRead();
    } catch (_) {
      if (!mounted) return;
      showPremiumSnackBar(
        context,
        'Couldn\u2019t mark notifications as read. Please try again.',
        haptic: false,
      );
    }
  }

  Future<void> _handleTap(AppNotification notification) async {
    if (!notification.isRead) {
      try {
        await ref
            .read(notificationActionsProvider.notifier)
            .markRead(notification.id);
      } catch (_) {
        // Marking read is best-effort; still open the destination.
      }
    }

    final deepLink = notification.deepLink;
    if (deepLink != null && deepLink.isNotEmpty && mounted) {
      context.push(deepLink);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final notifications = ref.watch(notificationsListProvider());
    final clock = ref.watch(serverClockProvider);

    final signedIn = auth.value?.step == AuthFlowStep.signedIn;
    final page = notifications.value;
    final hasUnread =
        page != null &&
        (page.unreadCount > 0 ||
            page.data.any((n) => !n.isRead) ||
            _older.any((n) => !n.isRead));

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(
        title: 'Notifications',
        actions: [
          if (signedIn && hasUnread)
            IconButton(
              icon: const Icon(AppIcons.checkCheck, size: 20),
              tooltip: 'Mark all read',
              onPressed: _markAllRead,
            ),
        ],
      ),
      body: auth.when(
        data: (state) {
          if (state.step != AuthFlowStep.signedIn) {
            return EmptyState(
              icon: AppIcons.bell,
              headline: 'No notifications',
              body: 'Sign in to see updates about your plans and orders.',
              ctaLabel: 'Sign in',
              onCtaTap: () => context.push(
                Uri(
                  path: AppRoutes.auth,
                  queryParameters: {'from': AppRoutes.notifications},
                ).toString(),
              ),
            );
          }

          return notifications.when(
            data: (response) {
              _syncFirstPage(response);
              final items = [...response.data, ..._older];

              if (items.isEmpty) {
                return const EmptyState(
                  icon: AppIcons.bell,
                  headline: 'You\'re all caught up.',
                  body:
                      'We\'ll notify you about installments, milestones, and orders.',
                );
              }

              final now = clock.nowUtc();
              final footer = _hasMore ? 1 : 0;

              return RefreshIndicator(
                color: AppColors.brandBurgundy,
                onRefresh: () async {
                  ref.invalidate(notificationsListProvider);
                  try {
                    await ref.read(notificationsListProvider().future);
                  } catch (_) {
                    // Error state renders on rebuild.
                  }
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  itemCount: items.length + footer,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.md),
                  itemBuilder: (context, index) {
                    if (index >= items.length) {
                      return _LoadMoreButton(
                        isLoading: _loadingMore,
                        onTap: _loadMore,
                      );
                    }
                    final staggerIndex = index > 8 ? 8 : index;
                    final item = items[index];
                    return StaggeredListItem(
                      index: staggerIndex,
                      child: _NotificationCard(
                        notification: item,
                        timeLabel: notificationRelativeTime(
                          item.createdAt,
                          now,
                        ),
                        onTap: () => _handleTap(item),
                      ),
                    );
                  },
                ),
              );
            },
            loading: () => const SkeletonList(),
            error: (error, _) => ErrorState(
              body: CustomerErrorCopy.message(error),
              onRetry: () => ref.invalidate(notificationsListProvider),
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

class _LoadMoreButton extends StatelessWidget {
  const _LoadMoreButton({required this.isLoading, required this.onTap});

  final bool isLoading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: isLoading
            ? const Padding(
                padding: EdgeInsets.all(AppSpacing.sm),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.brandBurgundy,
                    ),
                  ),
                ),
              )
            : TextButton(
                onPressed: onTap,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: AppColors.brandBurgundy,
                ),
                child: Text(
                  'Show older notifications',
                  style: AppTypography.uiLabel.copyWith(
                    color: AppColors.brandBurgundy,
                  ),
                ),
              ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.timeLabel,
    required this.onTap,
  });

  final AppNotification notification;
  final String timeLabel;
  final VoidCallback onTap;

  static final _unreadTint = Color.alphaBlend(
    AppColors.goldTrace,
    AppColors.bgWhite,
  );

  @override
  Widget build(BuildContext context) {
    final unread = !notification.isRead;
    return Semantics(
      label: unread ? 'Unread' : null,
      child: EditorialPanel(
        onTap: onTap,
        color: unread ? _unreadTint : AppColors.bgWhite,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    notification.title,
                    style: AppTypography.uiBodyMD.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: unread ? FontWeight.w500 : FontWeight.normal,
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: AppMotion.stateTransition,
                  child: unread
                      ? Padding(
                          key: const ValueKey('unread'),
                          padding: const EdgeInsets.only(
                            left: AppSpacing.xs,
                            top: 6,
                          ),
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.brandBurgundy,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('read')),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(notification.body, style: AppTypography.uiBodySM),
            if (timeLabel.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                timeLabel,
                style: AppTypography.uiCaption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
