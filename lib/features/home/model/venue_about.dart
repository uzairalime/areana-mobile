import '../../../core/utils/slot_time_format.dart';
import 'areana_models.dart';

/// Every sport this venue actually offers, without duplicates.
/// Detail responses list court sports; a card only carries the first one.
List<String> venueSportLabels({
  String sport = '',
  List<String> sports = const [],
  List<AreanaCourt> courts = const [],
}) {
  final labels = <String>[];
  void add(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    final exists = labels.any(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    if (!exists) labels.add(trimmed);
  }

  for (final item in sports) {
    add(item);
  }
  for (final court in courts) {
    add(court.sport);
  }
  add(sport);
  return labels;
}

/// Written description when the venue has one. Otherwise a short
/// summary of the facts already on the venue and its courts.
String venueAboutText({
  required String name,
  required String location,
  String sport = '',
  String description = '',
  List<String> amenities = const [],
  List<AreanaCourt> courts = const [],
}) {
  final written = description.trim();
  if (written.isNotEmpty) return written;
  final title = name.trim();
  if (title.isEmpty) return '';

  final sports = <String>[];
  void addSport(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    final exists = sports.any(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    if (!exists) sports.add(trimmed);
  }

  for (final court in courts) {
    addSport(court.sport);
  }
  addSport(sport);

  final indoor = courts.any((court) => court.indoor);
  final outdoor = courts.any((court) => !court.indoor);
  final setting = switch ((courts.isNotEmpty, indoor, outdoor)) {
    (false, _, _) => '',
    (_, true, true) => 'indoor and outdoor courts',
    (_, true, false) => 'indoor courts',
    (_, false, true) => 'outdoor courts',
    _ => '',
  };

  final sportLabel = sports.isEmpty
      ? 'sports'
      : _join(sports.map((item) => item.toLowerCase()).toList());
  final place = location.trim();
  final buffer = StringBuffer()
    ..write(title)
    ..write(' is a ')
    ..write(sportLabel)
    ..write(' venue');
  if (place.isNotEmpty) {
    buffer
      ..write(' at ')
      ..write(place);
  }
  buffer.write('.');
  if (setting.isNotEmpty) {
    buffer
      ..write(' It has ')
      ..write(setting)
      ..write('.');
  }
  final extras = [
    for (final amenity in amenities)
      if (amenity.trim().isNotEmpty) amenity.trim(),
  ];
  if (extras.isNotEmpty) {
    buffer
      ..write(' On site: ')
      ..write(_join(extras))
      ..write('.');
  }
  return buffer.toString();
}

/// Hours from the loaded courts. Empty until detail arrives.
String venueHoursLabel(List<AreanaCourt> courts) {
  if (courts.isEmpty) return '';
  final open = courts.map((court) => court.openMinutes).reduce(
    (a, b) => a < b ? a : b,
  );
  final close = courts.map((court) => court.closeMinutes).reduce(
    (a, b) => a > b ? a : b,
  );
  if (open == 0 && close == 0) return '';
  return SlotTimeFormat.range12(open, close);
}

String _join(List<String> items) {
  if (items.length <= 1) return items.join();
  if (items.length == 2) return '${items[0]} and ${items[1]}';
  return '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}';
}
