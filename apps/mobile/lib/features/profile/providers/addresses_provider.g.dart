// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'addresses_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(addressesRepository)
const addressesRepositoryProvider = AddressesRepositoryProvider._();

final class AddressesRepositoryProvider
    extends
        $FunctionalProvider<
          AddressesRepository,
          AddressesRepository,
          AddressesRepository
        >
    with $Provider<AddressesRepository> {
  const AddressesRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressesRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressesRepositoryHash();

  @$internal
  @override
  $ProviderElement<AddressesRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  AddressesRepository create(Ref ref) {
    return addressesRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AddressesRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AddressesRepository>(value),
    );
  }
}

String _$addressesRepositoryHash() =>
    r'c6039c5d4d7699763c451ee45ec5875d9be1cbb5';

/// The single source of truth for saved addresses.
///
/// keepAlive so Profile → Saved Addresses and Checkout read the same cached
/// list; every mutation in [AddressActions] refetches it, so an address saved
/// anywhere appears everywhere (this was the "No delivery address found in
/// checkout" bug).

@ProviderFor(userAddresses)
const userAddressesProvider = UserAddressesProvider._();

/// The single source of truth for saved addresses.
///
/// keepAlive so Profile → Saved Addresses and Checkout read the same cached
/// list; every mutation in [AddressActions] refetches it, so an address saved
/// anywhere appears everywhere (this was the "No delivery address found in
/// checkout" bug).

final class UserAddressesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<UserAddress>>,
          List<UserAddress>,
          FutureOr<List<UserAddress>>
        >
    with
        $FutureModifier<List<UserAddress>>,
        $FutureProvider<List<UserAddress>> {
  /// The single source of truth for saved addresses.
  ///
  /// keepAlive so Profile → Saved Addresses and Checkout read the same cached
  /// list; every mutation in [AddressActions] refetches it, so an address saved
  /// anywhere appears everywhere (this was the "No delivery address found in
  /// checkout" bug).
  const UserAddressesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'userAddressesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$userAddressesHash();

  @$internal
  @override
  $FutureProviderElement<List<UserAddress>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<UserAddress>> create(Ref ref) {
    return userAddresses(ref);
  }
}

String _$userAddressesHash() => r'a77f83dcc20dff75294dd8123361279d24ba0bdb';

/// Serviceability + delivery days for a pincode (cached per pincode).

@ProviderFor(pincodeServiceability)
const pincodeServiceabilityProvider = PincodeServiceabilityFamily._();

/// Serviceability + delivery days for a pincode (cached per pincode).

final class PincodeServiceabilityProvider
    extends
        $FunctionalProvider<
          AsyncValue<PincodeValidation>,
          PincodeValidation,
          FutureOr<PincodeValidation>
        >
    with
        $FutureModifier<PincodeValidation>,
        $FutureProvider<PincodeValidation> {
  /// Serviceability + delivery days for a pincode (cached per pincode).
  const PincodeServiceabilityProvider._({
    required PincodeServiceabilityFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'pincodeServiceabilityProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$pincodeServiceabilityHash();

  @override
  String toString() {
    return r'pincodeServiceabilityProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<PincodeValidation> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PincodeValidation> create(Ref ref) {
    final argument = this.argument as String;
    return pincodeServiceability(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is PincodeServiceabilityProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$pincodeServiceabilityHash() =>
    r'fedb2be2bba3b842b1ba7055b64bccab2945bae8';

/// Serviceability + delivery days for a pincode (cached per pincode).

final class PincodeServiceabilityFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<PincodeValidation>, String> {
  const PincodeServiceabilityFamily._()
    : super(
        retry: null,
        name: r'pincodeServiceabilityProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Serviceability + delivery days for a pincode (cached per pincode).

  PincodeServiceabilityProvider call(String pincode) =>
      PincodeServiceabilityProvider._(argument: pincode, from: this);

  @override
  String toString() => r'pincodeServiceabilityProvider';
}

@ProviderFor(AddressActions)
const addressActionsProvider = AddressActionsProvider._();

final class AddressActionsProvider
    extends $AsyncNotifierProvider<AddressActions, void> {
  const AddressActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'addressActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$addressActionsHash();

  @$internal
  @override
  AddressActions create() => AddressActions();
}

String _$addressActionsHash() => r'b6d4ad445a025fb7069b286cbd3bd293e38939dc';

abstract class _$AddressActions extends $AsyncNotifier<void> {
  FutureOr<void> build();
  @$mustCallSuper
  @override
  void runBuild() {
    build();
    final ref = this.ref as $Ref<AsyncValue<void>, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, void>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    element.handleValue(ref, null);
  }
}
