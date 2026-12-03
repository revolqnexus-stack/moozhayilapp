import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/empty_state.dart';
import '../../../components/feedback/error_state.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/surfaces/static_map.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/showroom_contact.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/store_location.dart';
import '../../../core/platform/device_location.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../providers/stores_provider.dart';

/// Store locator.
///
/// Opens on the full list of showrooms (never on "No stores found"). "Near me"
/// asks for location and sorts by distance. One search field; the empty state
/// appears only after a search that matched nothing.
class StoreLocatorScreen extends ConsumerStatefulWidget {
  const StoreLocatorScreen({super.key});

  @override
  ConsumerState<StoreLocatorScreen> createState() => _StoreLocatorScreenState();
}

class _StoreLocatorScreenState extends ConsumerState<StoreLocatorScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String? _query;
  double? _lat;
  double? _lng;
  bool _locating = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      final q = value.trim();
      setState(() => _query = q.isEmpty ? null : q);
    });
    setState(() {}); // toggles the clear button
  }

  void _clearSearch() {
    _debounce?.cancel();
    _search.clear();
    setState(() => _query = null);
  }

  Future<void> _nearMe() async {
    setState(() => _locating = true);
    try {
      final here = await DeviceLocation.currentAddress();
      if (mounted) {
        setState(() {
          _lat = here.latitude;
          _lng = here.longitude;
        });
      }
    } on DeviceLocationException catch (e) {
      if (mounted) showPremiumSnackBar(context, e.message, haptic: false);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final args = (q: _query, lat: _lat, lng: _lng);
    final stores = ref.watch(
      storesListProvider(q: args.q, lat: args.lat, lng: args.lng),
    );

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: 'Store locator'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.xs,
            ),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: _onSearchChanged,
              onSubmitted: (v) {
                _debounce?.cancel();
                setState(() => _query = v.trim().isEmpty ? null : v.trim());
              },
              cursorColor: AppColors.brandBurgundy,
              style: AppInputStyle.valueStyle,
              decoration: AppInputStyle.decoration(
                hintText: 'Search city, area or pincode',
                prefix: const Padding(
                  padding: EdgeInsets.only(
                    left: AppSpacing.md,
                    right: AppSpacing.xs,
                  ),
                  child: Icon(
                    AppIcons.search,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ),
                suffix: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(AppIcons.close, size: 18),
                        color: AppColors.textSecondary,
                        onPressed: _clearSearch,
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _lat != null ? 'Sorted by distance' : 'All showrooms',
                    style: AppTypography.uiBodySM,
                  ),
                ),
                TextButton.icon(
                  onPressed: _locating ? null : _nearMe,
                  icon: _locating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(AppIcons.location, size: 16),
                  label: const Text('Near me'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.brandBurgundy,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.normal,
              child: stores.when(
                loading: () => const SkeletonList(count: 2, showThumb: false),
                error: (error, _) => Center(
                  child: ErrorState(
                    headline: 'We couldn\u2019t load showrooms',
                    body: CustomerErrorCopy.message(error),
                    onRetry: () => ref.invalidate(storesListProvider),
                  ),
                ),
                data: (response) {
                  var list = response.stores;
                  if (list.isEmpty && _query != null) {
                    return Center(
                      child: EmptyState(
                        icon: AppIcons.store,
                        headline: 'No showrooms match \u201c$_query\u201d',
                        body:
                            'Try a different city or pincode, or see all showrooms.',
                        ctaLabel: 'Show all showrooms',
                        onCtaTap: _clearSearch,
                      ),
                    );
                  }
                  // Nothing configured server-side yet: show the flagship.
                  if (list.isEmpty) list = [_flagship];
                  if (_lat != null) {
                    list = [...list]
                      ..sort(
                        (a, b) => (a.distanceKm ?? 1e9).compareTo(
                          b.distanceKm ?? 1e9,
                        ),
                      );
                  }
                  return RefreshIndicator(
                    color: AppColors.brandBurgundy,
                    onRefresh: () async => ref.invalidate(storesListProvider),
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.xs,
                        AppSpacing.md,
                        AppSpacing.lg + MediaQuery.paddingOf(context).bottom,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.md),
                      itemBuilder: (_, i) => _StoreCard(store: list[i]),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Flagship showroom shown when the API has no stores configured.
const _flagship = StoreLocation(
  id: 'flagship-pala',
  name: ShowroomContact.name,
  address: 'State Highway 8, Pala - Ponkunnam Rd',
  city: 'Pala',
  state: 'Kerala',
  pincode: '686575',
  phone: ShowroomContact.phoneDisplay,
  latitude: 9.713293,
  longitude: 76.685694,
  openingHours: {
    'mon': '09:30-20:00',
    'tue': '09:30-20:00',
    'wed': '09:30-20:00',
    'thu': '09:30-20:00',
    'fri': '09:30-20:00',
    'sat': '09:30-20:00',
    'sun': 'closed',
  },
  isOpenNow: false,
);

class _StoreCard extends StatelessWidget {
  const _StoreCard({required this.store});

  final StoreLocation store;

  static const _days = ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'];
  static const _dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String _fmt(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.first) ?? 0;
    final m = parts.length > 1 ? parts[1] : '00';
    final suffix = h >= 12 ? 'pm' : 'am';
    final h12 = h % 12 == 0 ? 12 : h % 12;
    return m == '00' ? '$h12$suffix' : '$h12:$m$suffix';
  }

  String _hoursFor(String? raw) {
    if (raw == null || raw == 'closed') return 'Closed';
    final parts = raw.split('-');
    if (parts.length != 2) return raw;
    return '${_fmt(parts[0])} \u2013 ${_fmt(parts[1])}';
  }

  bool _openNow() {
    final now = DateTime.now();
    final raw = store.openingHours[_days[now.weekday - 1]];
    if (raw == null || raw == 'closed') return false;
    final parts = raw.split('-');
    if (parts.length != 2) return store.isOpenNow;
    int mins(String t) {
      final p = t.split(':');
      return (int.tryParse(p[0]) ?? 0) * 60 +
          (int.tryParse(p.length > 1 ? p[1] : '0') ?? 0);
    }

    final m = now.hour * 60 + now.minute;
    return m >= mins(parts[0]) && m <= mins(parts[1]);
  }

  Future<void> _launch(BuildContext context, Uri uri) async {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      showPremiumSnackBar(
        context,
        'Could not open. Please try again.',
        haptic: false,
      );
    }
  }

  Uri get _directions => Uri.parse(
    'https://www.google.com/maps/dir/?api=1&destination=${store.latitude},${store.longitude}',
  );

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now().weekday - 1;
    final open = _openNow();
    final phoneDigits = store.phone.replaceAll(RegExp(r'[^\d+]'), '');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.bgWhite,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StaticMap(
            latitude: store.latitude,
            longitude: store.longitude,
            onTap: () => _launch(context, _directions),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.xs,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(store.name, style: AppTypography.headingSM),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: open
                            ? AppColors.successSurface
                            : AppColors.pearl,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Text(
                        open ? 'Open now' : 'Closed',
                        style: AppTypography.uiLabel.copyWith(
                          color: open
                              ? AppColors.success
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${store.address}, ${store.city}, ${store.state} ${store.pincode}',
                  style: AppTypography.uiBodyMD,
                ),
                if (store.distanceKm != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    '${store.distanceKm!.toStringAsFixed(1)} km away',
                    style: AppTypography.uiBodySM.copyWith(
                      color: AppColors.goldText,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        AppIcons.clock,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          text: 'Today ',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                          children: [
                            TextSpan(
                              text: _hoursFor(store.openingHours[_days[today]]),
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            if (store.openingHours.values.toSet().length > 1)
                              TextSpan(
                                text:
                                    ' \u00b7 ${[for (var i = 0; i < 7; i++)
                                      if (store.openingHours[_days[i]] == 'closed') 'closed ${_dayNames[i]}'].join(', ')}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                          ],
                        ),
                        style: AppTypography.uiBodySM.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: SecondaryButton(
                        label: 'Call',
                        iconLeft: AppIcons.phone,
                        isFullWidth: true,
                        onTap: () =>
                            _launch(context, Uri.parse('tel:$phoneDigits')),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: PrimaryButton(
                        label: 'Directions',
                        iconLeft: AppIcons.directions,
                        isFullWidth: true,
                        onTap: () => _launch(context, _directions),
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
