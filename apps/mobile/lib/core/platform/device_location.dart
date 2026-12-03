import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Result of a one-shot GPS fix + reverse geocode.
class DeviceAddress {
  const DeviceAddress({
    required this.latitude,
    required this.longitude,
    this.pincode,
    this.locality,
    this.subLocality,
    this.district,
    this.state,
    this.street,
    this.premise,
  });

  final double latitude;
  final double longitude;
  final String? pincode;
  final String? locality;
  final String? subLocality;
  final String? district;
  final String? state;
  final String? street;
  final String? premise;

  factory DeviceAddress.fromMap(Map<Object?, Object?> map) {
    String? str(String key) {
      final value = map[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    final street = [
      str('subThoroughfare'),
      str('thoroughfare'),
    ].whereType<String>().join(' ');
    return DeviceAddress(
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      pincode: str('postalCode'),
      locality: str('locality'),
      subLocality: str('subLocality'),
      district: str('subAdminArea'),
      state: str('adminArea'),
      street: street.isEmpty ? null : street,
      premise: str('featureName'),
    );
  }
}

/// Failure reasons surfaced to the customer.
enum DeviceLocationError { permissionDenied, disabled, unavailable }

class DeviceLocationException implements Exception {
  const DeviceLocationException(this.reason, this.message);

  final DeviceLocationError reason;
  final String message;

  @override
  String toString() => message;
}

/// `moozhayil/location` platform channel (MainActivity.kt / AppDelegate.swift).
abstract final class DeviceLocation {
  static const _channel = MethodChannel('moozhayil/location');

  static bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<DeviceAddress> currentAddress() async {
    if (!isSupported) {
      throw const DeviceLocationException(
        DeviceLocationError.unavailable,
        'Location is not available on this device. Enter your pincode instead.',
      );
    }
    try {
      final result = await _channel
          .invokeMapMethod<Object?, Object?>('currentAddress')
          .timeout(const Duration(seconds: 25));
      if (result == null) {
        throw const DeviceLocationException(
          DeviceLocationError.unavailable,
          'We couldn\u2019t find your location. Enter your pincode instead.',
        );
      }
      return DeviceAddress.fromMap(result);
    } on PlatformException catch (error) {
      throw switch (error.code) {
        'PERMISSION_DENIED' => const DeviceLocationException(
          DeviceLocationError.permissionDenied,
          'Allow location access in Settings, or enter your pincode.',
        ),
        'DISABLED' => const DeviceLocationException(
          DeviceLocationError.disabled,
          'Turn on location services, or enter your pincode.',
        ),
        _ => const DeviceLocationException(
          DeviceLocationError.unavailable,
          'We couldn\u2019t find your location. Enter your pincode instead.',
        ),
      };
    } on MissingPluginException {
      throw const DeviceLocationException(
        DeviceLocationError.unavailable,
        'Location is not available on this device. Enter your pincode instead.',
      );
    }
  }
}
