import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../components/buttons/primary_button.dart';
import '../../../components/buttons/secondary_button.dart';
import '../../../components/feedback/premium_snackbar.dart';
import '../../../components/feedback/skeletons.dart';
import '../../../components/icons/app_icons.dart';
import '../../../components/inputs/phone_field.dart';
import '../../../components/inputs/text_input.dart';
import '../../../components/navigation/top_app_bar.dart';
import '../../../components/surfaces/sticky_bottom_bar.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/indian_states.dart';
import '../../../core/constants/motion.dart';
import '../../../core/constants/radii.dart';
import '../../../core/constants/spacing.dart';
import '../../../core/constants/typography.dart';
import '../../../core/models/address.dart';
import '../../../core/platform/device_location.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/pincode_lookup_service.dart';
import '../../../core/utils/app_haptics.dart';
import '../../../core/utils/customer_error_copy.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/utils/text_normalise.dart';
import '../../auth/providers/auth_provider.dart';
import '../providers/addresses_provider.dart';

/// Full-screen add / edit address form.
///
/// Order: current location · name · mobile · PINCODE (fills city/district/
/// state) · house · street/area · landmark · city · district · state ·
/// type chips · default toggle. Sticky "Save address" above the safe area.
///
/// Pops with the saved [UserAddress] so callers (Saved Addresses, Checkout)
/// can select it immediately.
class AddressFormScreen extends ConsumerStatefulWidget {
  const AddressFormScreen({super.key, this.addressId});

  /// When set, the form edits this saved address.
  final String? addressId;

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _name = TextEditingController();
  final _pincode = TextEditingController();
  final _line1 = TextEditingController();
  final _line2 = TextEditingController();
  final _landmark = TextEditingController();
  final _city = TextEditingController();
  final _district = TextEditingController();
  String _phoneDigits = '';
  String? _state;
  String _type = 'home';
  bool _isDefault = false;

  bool _submitted = false;
  bool _saving = false;
  bool _locating = false;
  String? _locationError;

  // Pincode lookup state.
  Timer? _pinDebounce;
  bool _pinLoading = false;
  String? _pinError;
  String? _pinInfo;
  List<String> _localities = const [];

  bool _initialised = false;
  UserAddress? _editing;

  @override
  void dispose() {
    _pinDebounce?.cancel();
    for (final c in [
      _name,
      _pincode,
      _line1,
      _line2,
      _landmark,
      _city,
      _district,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _initFrom(List<UserAddress> saved) {
    if (_initialised) return;
    _initialised = true;
    final id = widget.addressId;
    UserAddress? existing;
    if (id != null) {
      for (final a in saved) {
        if (a.id == id) existing = a;
      }
    }
    if (existing != null) {
      _editing = existing;
      _name.text = existing.fullName;
      _phoneDigits = indianMobileDigitsOnly(existing.phone);
      _pincode.text = existing.pincode;
      _line1.text = existing.line1;
      _line2.text = existing.line2 ?? '';
      _landmark.text = existing.landmark ?? '';
      _city.text = existing.city;
      _district.text = existing.district ?? '';
      _state = IndianStates.match(existing.state) ?? existing.state;
      _type = existing.addressType ?? _typeFromLabel(existing.label);
      _isDefault = existing.isDefault;
    } else {
      // New address: pre-fill the account holder's name and number, and make
      // the first address the default.
      final user = ref.read(authControllerProvider).value?.user;
      _name.text = user?.name ?? '';
      _phoneDigits = indianMobileDigitsOnly(user?.phone ?? '');
      _isDefault = saved.isEmpty;
    }
  }

  String _typeFromLabel(String? label) {
    final l = label?.toLowerCase() ?? '';
    if (l.contains('work') || l.contains('office')) return 'work';
    if (l.contains('home')) return 'home';
    return l.isEmpty ? 'home' : 'other';
  }

  // ── Validation ──────────────────────────────────────────────────────────

  String? get _nameError {
    final v = _name.text.trim();
    if (v.isEmpty) return 'Enter the recipient\u2019s full name';
    if (!RegExp(r"^[A-Za-z][A-Za-z .'\-]{1,}$").hasMatch(v)) {
      return 'Use letters only';
    }
    return null;
  }

  String? get _phoneError =>
      indianMobileError(_phoneDigits, complete: _submitted);

  String? get _pincodeError {
    final v = _pincode.text.trim();
    if (v.isEmpty) return _submitted ? 'Enter a 6-digit pincode' : null;
    if (!RegExp(r'^[1-9]\d{0,5}$').hasMatch(v)) {
      return 'Pincodes are 6 digits and don\u2019t start with 0';
    }
    if (v.length < 6) return _submitted ? 'Enter all 6 digits' : null;
    return _pinError;
  }

  String? _required(TextEditingController c, String message) =>
      c.text.trim().isEmpty ? message : null;

  String? get _line1Error => _required(_line1, 'Enter house / flat number');
  String? get _line2Error => _required(_line2, 'Enter street or area');
  String? get _cityError => _required(_city, 'Enter city or town');
  String? get _stateError => _state == null ? 'Select a state' : null;

  bool get _isValid =>
      _nameError == null &&
      isValidIndianMobileDigits(_phoneDigits) &&
      _pincode.text.trim().length == 6 &&
      _pincodeError == null &&
      _line1Error == null &&
      _line2Error == null &&
      _cityError == null &&
      _stateError == null;

  String? _show(String? error) => _submitted ? error : null;

  // ── Pincode lookup ─────────────────────────────────────────────────────

  void _onPincodeChanged(String value) {
    _pinDebounce?.cancel();
    setState(() {
      _pinError = null;
      _pinInfo = null;
    });
    if (value.length == 6 && RegExp(r'^[1-9]\d{5}$').hasMatch(value)) {
      _pinDebounce = Timer(const Duration(milliseconds: 250), () {
        unawaited(_lookupPincode(value));
      });
    }
  }

  Future<void> _lookupPincode(String pin, {bool overwrite = true}) async {
    setState(() => _pinLoading = true);
    PincodePlace? place;
    PincodeValidation? service;
    Object? serviceError;
    try {
      final results = await Future.wait<Object?>([
        ref
            .read(pincodeLookupServiceProvider)
            .lookup(pin)
            .catchError((Object _) => null),
        ref
            .read(addressActionsProvider.notifier)
            .validatePincode(pin)
            .then<Object?>((v) => v)
            .catchError((Object e) {
              serviceError = e;
              return null;
            }),
      ]);
      place = results[0] as PincodePlace?;
      service = results[1] as PincodeValidation?;
    } finally {
      if (mounted) setState(() => _pinLoading = false);
    }
    if (!mounted || _pincode.text != pin) return;

    setState(() {
      if (service != null && !service.serviceable) {
        _pinError = 'We don\u2019t deliver to this pincode yet';
      } else if (place == null && service == null && serviceError == null) {
        _pinError = 'We couldn\u2019t find this pincode';
      } else if (service?.estimatedDeliveryDays != null) {
        _pinInfo =
            'Delivers in ${service!.estimatedDeliveryDays} days \u00b7 insured';
      }

      final city = place?.city ?? service?.city;
      final state = IndianStates.match(place?.state ?? service?.state);
      if (city != null && (overwrite || _city.text.trim().isEmpty)) {
        _city.text = city;
      }
      if (place?.district != null &&
          (overwrite || _district.text.trim().isEmpty)) {
        _district.text = place!.district!;
      }
      if (state != null && (overwrite || _state == null)) _state = state;
      _localities = place?.localities ?? const [];
    });
  }

  // ── Current location ───────────────────────────────────────────────────

  Future<void> _useCurrentLocation() async {
    AppHaptics.primaryTick();
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final here = await DeviceLocation.currentAddress();
      if (!mounted) return;
      setState(() {
        if (here.street != null && _line2.text.trim().isEmpty) {
          _line2.text = [
            here.street,
            here.subLocality,
          ].whereType<String>().join(', ');
        } else if (here.subLocality != null && _line2.text.trim().isEmpty) {
          _line2.text = here.subLocality!;
        }
        if (here.locality != null) _city.text = here.locality!;
        if (here.district != null) {
          _district.text = TextNormalise.titleCase(here.district!);
        }
        final state = IndianStates.match(here.state);
        if (state != null) _state = state;
        if (here.pincode != null) _pincode.text = here.pincode!;
      });
      if (here.pincode != null) {
        await _lookupPincode(here.pincode!, overwrite: false);
      }
    } on DeviceLocationException catch (error) {
      if (mounted) setState(() => _locationError = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _locationError =
              'We couldn\u2019t find your location. Enter your pincode instead.',
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  // ── Save ───────────────────────────────────────────────────────────────

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_isValid) {
      AppHaptics.error();
      return;
    }

    final place = TextNormalise.cityAndDistrict(
      _city.text,
      district: _district.text,
    );
    final input = AddressInput(
      fullName: TextNormalise.titleCase(_name.text),
      phoneE164: '+91${_phoneDigits.replaceAll(RegExp(r'\D'), '')}',
      line1: TextNormalise.tidy(_line1.text),
      line2: TextNormalise.tidy(_line2.text),
      landmark: TextNormalise.tidy(_landmark.text),
      city: place.city,
      district: place.district,
      state: _state!,
      pincode: _pincode.text.trim(),
      addressType: _type,
      isDefault: _isDefault,
    );

    setState(() => _saving = true);
    try {
      final actions = ref.read(addressActionsProvider.notifier);
      final saved = _editing == null
          ? await actions.createAddress(input)
          : await actions.updateAddress(_editing!.id, input);
      if (!mounted) return;
      AppHaptics.success();
      showPremiumSnackBar(context, 'Address saved', haptic: false);
      context.pop(saved);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'PINCODE_NOT_SERVICEABLE') {
        setState(() => _pinError = 'We don\u2019t deliver to this pincode yet');
      } else {
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    } catch (error) {
      if (mounted) {
        showPremiumSnackBar(
          context,
          CustomerErrorCopy.message(error),
          haptic: false,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _pickState() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * 0.7,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  0,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Select state', style: AppTypography.headingMD),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: IndianStates.all.length,
                  itemBuilder: (_, index) {
                    final state = IndianStates.all[index];
                    final selected = state == _state;
                    return ListTile(
                      title: Text(
                        state,
                        style: AppTypography.uiBodyLG.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: selected
                              ? FontWeight.w500
                              : FontWeight.w400,
                        ),
                      ),
                      trailing: selected
                          ? const Icon(
                              AppIcons.check,
                              color: AppColors.brandBurgundy,
                            )
                          : null,
                      onTap: () => Navigator.of(sheetContext).pop(state),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (chosen != null && mounted) setState(() => _state = chosen);
  }

  @override
  Widget build(BuildContext context) {
    final savedAsync = ref.watch(userAddressesProvider);
    if (!_initialised && !savedAsync.hasValue && savedAsync.isLoading) {
      // Wait for the saved list so "edit" can pre-fill and "new" knows
      // whether this will be the first (default) address.
      return Scaffold(
        backgroundColor: AppColors.paper,
        appBar: AppTopBar.detail(
          title: widget.addressId == null ? 'Add address' : 'Edit address',
        ),
        body: const SkeletonList(count: 4, showThumb: false),
      );
    }
    final saved = savedAsync.value ?? const [];
    _initFrom(saved);
    final isEdit = _editing != null;

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppTopBar.detail(title: isEdit ? 'Edit address' : 'Add address'),
      body: Column(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => FocusScope.of(context).unfocus(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.xl,
                ),
                children: [
                  SecondaryButton(
                    label: _locating
                        ? 'Finding your location'
                        : 'Use my current location',
                    iconLeft: AppIcons.location,
                    isLoading: _locating,
                    isFullWidth: true,
                    onTap: _useCurrentLocation,
                  ),
                  if (_locationError != null)
                    AppInputStyle.error(_locationError!),
                  const SizedBox(height: AppSpacing.lg),
                  _SectionTitle('Contact'),
                  AppTextInput(
                    controller: _name,
                    label: 'Full name',
                    placeholder: 'Anna Joseph',
                    value: _name.text,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    errorText: _show(_nameError),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  IndianPhoneField(
                    initialDigits: _phoneDigits,
                    label: 'Mobile number',
                    textInputAction: TextInputAction.next,
                    errorText: _show(_phoneError),
                    helperText: 'For delivery updates and the courier',
                    onChanged: (digits) =>
                        setState(() => _phoneDigits = digits),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SectionTitle('Address'),
                  AppTextInput(
                    controller: _pincode,
                    label: 'Pincode',
                    placeholder: '686575',
                    value: _pincode.text,
                    keyboardType: const TextInputType.numberWithOptions(),
                    autofillHints: const [AutofillHints.postalCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    errorText: _pincodeError,
                    helperText:
                        _pinInfo ?? 'City and state fill in automatically',
                    suffix: _pinLoading
                        ? const Padding(
                            padding: EdgeInsets.all(AppSpacing.sm),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.brandBurgundy,
                              ),
                            ),
                          )
                        : (_pinInfo != null
                              ? const Icon(
                                  AppIcons.check,
                                  size: 20,
                                  color: AppColors.success,
                                )
                              : null),
                    onChanged: _onPincodeChanged,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextInput(
                    controller: _line1,
                    label: 'House / Flat no., Building',
                    placeholder: 'Kunnel House, Flat 4B',
                    value: _line1.text,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.streetAddressLine1],
                    textInputAction: TextInputAction.next,
                    errorText: _show(_line1Error),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextInput(
                    controller: _line2,
                    label: 'Street / Area',
                    placeholder: 'Kottayam Road, Arunapuram',
                    value: _line2.text,
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.streetAddressLine2],
                    textInputAction: TextInputAction.next,
                    errorText: _show(_line2Error),
                    onChanged: (_) => setState(() {}),
                  ),
                  if (_localities.isNotEmpty && _line2.text.trim().isEmpty) ...[
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        for (final locality in _localities.take(4))
                          ActionChip(
                            label: Text(locality),
                            labelStyle: AppTypography.uiBodySM.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            backgroundColor: AppColors.bgWhite,
                            side: const BorderSide(color: AppColors.border),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.chip,
                              ),
                            ),
                            onPressed: () =>
                                setState(() => _line2.text = locality),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  AppTextInput(
                    controller: _landmark,
                    label: 'Landmark',
                    optional: true,
                    placeholder: 'Near St. Thomas Church',
                    value: _landmark.text,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    helperText: 'Helps the courier find you faster',
                    onChanged: (_) {},
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextInput(
                          controller: _city,
                          label: 'City / Town',
                          placeholder: 'Pala',
                          value: _city.text,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.addressCity],
                          errorText: _show(_cityError),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: AppTextInput(
                          controller: _district,
                          label: 'District',
                          optional: true,
                          placeholder: 'Kottayam',
                          value: _district.text,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) {},
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _StateDropdown(
                    value: _state,
                    errorText: _show(_stateError),
                    onTap: _pickState,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SectionTitle('Save as'),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      for (final (value, label, icon) in const [
                        ('home', 'Home', AppIcons.home),
                        ('work', 'Work', AppIcons.store),
                        ('other', 'Other', AppIcons.addresses),
                      ])
                        _TypeChip(
                          label: label,
                          icon: icon,
                          selected: _type == value,
                          onTap: () => setState(() => _type = value),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.bgWhite,
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: SwitchListTile.adaptive(
                      value: _isDefault,
                      onChanged: (_editing?.isDefault ?? false)
                          ? null
                          : (v) => setState(() => _isDefault = v),
                      activeTrackColor: AppColors.brandBurgundy,
                      title: Text(
                        'Set as default address',
                        style: AppTypography.uiBodyLG.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        'Used automatically at checkout',
                        style: AppTypography.uiBodySM,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          StickyBottomBar(
            top: _submitted && !_isValid
                ? Text(
                    'Please fix the highlighted fields',
                    textAlign: TextAlign.center,
                    style: AppTypography.uiCaption.copyWith(
                      color: AppColors.error,
                    ),
                  )
                : null,
            child: PrimaryButton(
              label: _saving ? 'Saving' : 'Save address',
              isFullWidth: true,
              isLoading: _saving,
              onTap: _save,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: AppTypography.headingSM),
    );
  }
}

class _StateDropdown extends StatelessWidget {
  const _StateDropdown({
    required this.value,
    required this.onTap,
    this.errorText,
  });

  final String? value;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final hasError = errorText != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppInputStyle.label('State'),
        Semantics(
          button: true,
          label: 'State, ${value ?? 'not selected'}',
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.input),
            child: AnimatedContainer(
              duration: AppMotion.fast,
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.bgWhite,
                borderRadius: BorderRadius.circular(AppRadius.input),
                border: Border.all(
                  color: hasError ? AppColors.error : AppColors.borderStrong,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      value ?? 'Select state',
                      style: value == null
                          ? AppInputStyle.hintStyle
                          : AppInputStyle.valueStyle,
                    ),
                  ),
                  const Icon(
                    AppIcons.chevronDown,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (hasError) AppInputStyle.error(errorText!),
      ],
    );
  }
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.cream : AppColors.textPrimary;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: () {
          AppHaptics.selection();
          onTap();
        },
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: selected ? AppColors.brandBurgundy : AppColors.bgWhite,
            borderRadius: BorderRadius.circular(AppRadius.chip),
            border: Border.all(
              color: selected
                  ? AppColors.brandBurgundy
                  : AppColors.borderStrong,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Text(
                label,
                style: AppTypography.uiBodyMD.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
