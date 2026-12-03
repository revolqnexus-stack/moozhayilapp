import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/models/address.dart';
import '../../../core/services/api_service.dart';
import '../../auth/providers/auth_provider.dart';

part 'addresses_provider.g.dart';

/// Payload for create/update. Optional fields are omitted when empty, never
/// sent as null-valued junk.
class AddressInput {
  const AddressInput({
    required this.fullName,
    required this.phoneE164,
    required this.line1,
    required this.line2,
    required this.city,
    required this.state,
    required this.pincode,
    this.landmark,
    this.district,
    this.addressType,
    this.isDefault = false,
  });

  final String fullName;
  final String phoneE164;
  final String line1;
  final String line2;
  final String? landmark;
  final String city;
  final String? district;
  final String state;
  final String pincode;

  /// home | work | other
  final String? addressType;
  final bool isDefault;

  Map<String, dynamic> toJson() => {
    'full_name': fullName,
    'phone': phoneE164,
    'line1': line1,
    'line2': line2,
    'landmark': (landmark == null || landmark!.isEmpty) ? null : landmark,
    'city': city,
    'district': (district == null || district!.isEmpty) ? null : district,
    'state': state,
    'pincode': pincode,
    'address_type': ?addressType,
    'label': ?_labelFor(addressType),
    'is_default': isDefault,
  };

  static String? _labelFor(String? type) => switch (type) {
    'home' => 'Home',
    'work' => 'Work',
    'other' => 'Other',
    _ => null,
  };
}

class AddressesRepository {
  const AddressesRepository(this._apiService);

  final ApiService _apiService;

  Future<List<UserAddress>> list() async {
    try {
      final response = await _apiService.client.get<Map<String, dynamic>>(
        '/addresses',
      );
      return AddressListResponse.fromJson(response.data!).addresses;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<UserAddress> create(AddressInput input) async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/addresses',
        data: input.toJson(),
      );
      return UserAddress.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<UserAddress> update(
    String addressId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _apiService.client.patch<Map<String, dynamic>>(
        '/addresses/$addressId',
        data: payload,
      );
      return UserAddress.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<void> remove(String addressId) async {
    try {
      await _apiService.client.delete<void>('/addresses/$addressId');
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }

  Future<PincodeValidation> validatePincode(String pincode) async {
    try {
      final response = await _apiService.client.post<Map<String, dynamic>>(
        '/addresses/validate-pincode',
        data: {'pincode': pincode},
      );
      return PincodeValidation.fromJson(response.data!);
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

@riverpod
AddressesRepository addressesRepository(Ref ref) {
  return AddressesRepository(ref.watch(apiServiceProvider));
}

/// The single source of truth for saved addresses.
///
/// keepAlive so Profile → Saved Addresses and Checkout read the same cached
/// list; every mutation in [AddressActions] refetches it, so an address saved
/// anywhere appears everywhere (this was the "No delivery address found in
/// checkout" bug).
@Riverpod(keepAlive: true)
Future<List<UserAddress>> userAddresses(Ref ref) async {
  if (watchSignedInUserId(ref) == null) {
    return const [];
  }

  return ref.watch(addressesRepositoryProvider).list();
}

/// Picks the address checkout should use: the current choice if it still
/// exists, else the default, else the newest.
UserAddress? preferredAddress(List<UserAddress> list, {String? selectedId}) {
  if (list.isEmpty) return null;
  if (selectedId != null) {
    for (final address in list) {
      if (address.id == selectedId) return address;
    }
  }
  for (final address in list) {
    if (address.isDefault) return address;
  }
  return list.first;
}

/// Serviceability + delivery days for a pincode (cached per pincode).
@riverpod
Future<PincodeValidation> pincodeServiceability(Ref ref, String pincode) {
  return ref.watch(addressesRepositoryProvider).validatePincode(pincode);
}

// keepAlive: these methods await network calls and then refresh the shared
// address list. An auto-dispose notifier can be disposed mid-await (nothing
// watches it), making the post-save refresh throw even though the save worked.
@Riverpod(keepAlive: true)
class AddressActions extends _$AddressActions {
  @override
  FutureOr<void> build() {}

  Future<PincodeValidation> validatePincode(String pincode) {
    return ref.read(addressesRepositoryProvider).validatePincode(pincode);
  }

  Future<void> _refresh() async {
    ref.invalidate(userAddressesProvider);
    try {
      await ref.read(userAddressesProvider.future);
    } catch (_) {
      // The list screen shows its own error + Retry.
    }
  }

  Future<UserAddress> createAddress(AddressInput input) async {
    final address = await ref.read(addressesRepositoryProvider).create(input);
    await _refresh();
    return address;
  }

  Future<UserAddress> updateAddress(String id, AddressInput input) async {
    final address = await ref
        .read(addressesRepositoryProvider)
        .update(id, input.toJson());
    await _refresh();
    return address;
  }

  Future<void> setDefault(String id) async {
    await ref.read(addressesRepositoryProvider).update(id, {
      'is_default': true,
    });
    await _refresh();
  }

  Future<void> deleteAddress(String addressId) async {
    await ref.read(addressesRepositoryProvider).remove(addressId);
    await _refresh();
  }
}
