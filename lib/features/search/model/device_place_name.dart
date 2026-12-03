import 'package:geocoding/geocoding.dart';

import 'search_models.dart';

/// Area and city from the device geocoder, used when the places API
/// only returns a generic "Current location" label.
String? placeNameFromParts({
  String? area,
  String? street,
  String? city,
  String? region,
  String? admin,
  String? name,
}) {
  String? first(List<String?> values) {
    for (final value in values) {
      final trimmed = value?.trim() ?? '';
      if (trimmed.isNotEmpty && !isGenericPlaceLabel(trimmed)) return trimmed;
    }
    return null;
  }

  final place = first([area, street, name]);
  final town = first([city, region, admin]);
  if (place != null && town != null && place.toLowerCase() != town.toLowerCase()) {
    return '$place, $town';
  }
  return town ?? place;
}

Future<String?> devicePlaceName(double lat, double lng) async {
  try {
    final marks = await Geocoding().placemarkFromCoordinates(lat, lng);
    if (marks.isEmpty) return null;
    final mark = marks.first;
    return placeNameFromParts(
      area: mark.subLocality,
      street: mark.thoroughfare,
      city: mark.locality,
      region: mark.subAdministrativeArea,
      admin: mark.administrativeArea,
      name: mark.name,
    );
  } catch (_) {
    return null;
  }
}
