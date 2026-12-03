/// States and union territories of India, for the address State dropdown.
abstract final class IndianStates {
  static const all = <String>[
    'Andaman and Nicobar Islands',
    'Andhra Pradesh',
    'Arunachal Pradesh',
    'Assam',
    'Bihar',
    'Chandigarh',
    'Chhattisgarh',
    'Dadra and Nagar Haveli and Daman and Diu',
    'Delhi',
    'Goa',
    'Gujarat',
    'Haryana',
    'Himachal Pradesh',
    'Jammu and Kashmir',
    'Jharkhand',
    'Karnataka',
    'Kerala',
    'Ladakh',
    'Lakshadweep',
    'Madhya Pradesh',
    'Maharashtra',
    'Manipur',
    'Meghalaya',
    'Mizoram',
    'Nagaland',
    'Odisha',
    'Puducherry',
    'Punjab',
    'Rajasthan',
    'Sikkim',
    'Tamil Nadu',
    'Telangana',
    'Tripura',
    'Uttar Pradesh',
    'Uttarakhand',
    'West Bengal',
  ];

  /// Maps API / geocoder spellings ("KERALA", "Orissa", "NCT of Delhi") to
  /// an entry of [all], or null when unknown.
  static String? match(String? raw) {
    if (raw == null) return null;
    final key = raw.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
    if (key.isEmpty) return null;
    const aliases = {
      'orissa': 'Odisha',
      'pondicherry': 'Puducherry',
      'nctofdelhi': 'Delhi',
      'newdelhi': 'Delhi',
      'jammukashmir': 'Jammu and Kashmir',
      'andamannicobarislands': 'Andaman and Nicobar Islands',
      'dadranagarhaveli': 'Dadra and Nagar Haveli and Daman and Diu',
      'damananddiu': 'Dadra and Nagar Haveli and Daman and Diu',
    };
    if (aliases.containsKey(key)) return aliases[key];
    for (final state in all) {
      if (state.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '') == key) {
        return state;
      }
    }
    return null;
  }
}
