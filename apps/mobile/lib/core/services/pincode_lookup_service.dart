import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/indian_states.dart';
import '../utils/text_normalise.dart';

/// Place details for a 6-digit Indian pincode.
class PincodePlace {
  const PincodePlace({
    required this.pincode,
    this.city,
    this.district,
    this.state,
    this.localities = const [],
  });

  final String pincode;
  final String? city;
  final String? district;

  /// Matched to [IndianStates.all] so the State dropdown can select it.
  final String? state;

  /// Post-office names in this pincode (useful as Street/Area hints).
  final List<String> localities;
}

/// India Post public pincode directory (api.postalpincode.in).
///
/// Used only to pre-fill City/District/State; the customer can edit them.
/// Serviceability is decided by our own API, not by this lookup.
class PincodeLookupService {
  PincodeLookupService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: 'https://api.postalpincode.in',
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              responseType: ResponseType.json,
            ),
          );

  final Dio _dio;
  final _cache = <String, PincodePlace?>{};

  /// Returns null when the pincode does not exist. Throws [DioException] on
  /// network failure so callers can fall back to manual entry.
  Future<PincodePlace?> lookup(String pincode) async {
    if (!RegExp(r'^[1-9]\d{5}$').hasMatch(pincode)) return null;
    if (_cache.containsKey(pincode)) return _cache[pincode];

    final response = await _dio.get<List<dynamic>>('/pincode/$pincode');
    final body = response.data;
    if (body == null || body.isEmpty) return null;
    final first = body.first;
    if (first is! Map || first['Status'] != 'Success') {
      _cache[pincode] = null;
      return null;
    }
    final offices =
        (first['PostOffice'] as List?)
            ?.whereType<Map<dynamic, dynamic>>()
            .toList() ??
        const [];
    if (offices.isEmpty) {
      _cache[pincode] = null;
      return null;
    }

    String? field(Map<dynamic, dynamic> office, String key) {
      final value = office[key];
      if (value is! String) return null;
      final trimmed = value.trim();
      return trimmed.isEmpty || trimmed.toUpperCase() == 'NA' ? null : trimmed;
    }

    Map<dynamic, dynamic>? officeOfType(String prefix) {
      for (final o in offices) {
        final type = field(o, 'BranchType') ?? '';
        if (type.toLowerCase().startsWith(prefix)) return o;
      }
      return null;
    }

    final office = offices.first;
    final district = field(office, 'District');
    // The head / sub post office is named after the town (e.g. 686575 →
    // "Pala"); branch offices are villages. Then taluk (Block), then district.
    final townOffice = officeOfType('head') ?? officeOfType('sub');
    final city =
        (townOffice == null ? null : field(townOffice, 'Name')) ??
        field(office, 'Block') ??
        district;
    final place = PincodePlace(
      pincode: pincode,
      city: city == null ? null : TextNormalise.titleCase(city),
      district: district == null ? null : TextNormalise.titleCase(district),
      state: IndianStates.match(field(office, 'State')),
      localities: [
        for (final o in offices)
          if (field(o, 'Name') case final name?) TextNormalise.titleCase(name),
      ],
    );
    _cache[pincode] = place;
    return place;
  }
}

final pincodeLookupServiceProvider = Provider<PincodeLookupService>(
  (ref) => PincodeLookupService(),
);
