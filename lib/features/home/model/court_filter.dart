import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import 'sport_game.dart';

enum CourtSortOption { recommended, priceHighLow, priceLowHigh, newest }

extension CourtSortOptionX on CourtSortOption {
  String get label => switch (this) {
    .recommended => 'Recommended',
    .priceHighLow => 'Highest price',
    .priceLowHigh => 'Lowest price',
    .newest => 'Newest',
  };
}

class CourtAmenityPreset extends Equatable {
  const CourtAmenityPreset({required this.name, required this.icon});

  final String name;
  final IconData icon;

  @override
  List<Object?> get props => [name];
}

class CourtSurfacePreset extends Equatable {
  const CourtSurfacePreset({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;

  @override
  List<Object?> get props => [id, label];
}

class CourtAreaPreset extends Equatable {
  const CourtAreaPreset({
    required this.id,
    required this.label,
    this.icon = Icons.location_on_outlined,
  });

  final String id;
  final String label;
  final IconData icon;

  @override
  List<Object?> get props => [id, label];
}

/// Static options for the court filter sheet (Pitchside domain).
abstract final class CourtFilterPresets {
  static const sortOptions = CourtSortOption.values;

  static const priceMin = 500;
  static const priceMax = 15000;
  static const priceDivisions = 29; // 500 PKR steps

  static const areas = <CourtAreaPreset>[
    CourtAreaPreset(id: 'dha', label: 'DHA'),
    CourtAreaPreset(id: 'gulberg', label: 'Gulberg'),
    CourtAreaPreset(id: 'bahria', label: 'Bahria'),
    CourtAreaPreset(id: 'model_town', label: 'Model Town'),
    CourtAreaPreset(id: 'johar', label: 'Johar Town'),
  ];

  /// Names match the amenities catalog the venues API stores.
  static IconData iconForAmenity(String name) {
    final key = name.trim().toLowerCase();
    for (final option in amenityOptions) {
      if (option.name.toLowerCase() == key) return option.icon;
    }
    return Icons.check_rounded;
  }

  static const amenityOptions = <CourtAmenityPreset>[
    CourtAmenityPreset(name: 'Parking', icon: Icons.local_parking_rounded),
    CourtAmenityPreset(name: 'Floodlights', icon: Icons.light_mode_outlined),
    CourtAmenityPreset(name: 'Changing Rooms', icon: Icons.checkroom_outlined),
    CourtAmenityPreset(name: 'Showers', icon: Icons.shower_outlined),
    CourtAmenityPreset(name: 'Washrooms', icon: Icons.wc_rounded),
    CourtAmenityPreset(name: 'Cafe', icon: Icons.local_cafe_outlined),
    CourtAmenityPreset(name: 'Seating Area', icon: Icons.event_seat_outlined),
    CourtAmenityPreset(
      name: 'First Aid',
      icon: Icons.medical_services_outlined,
    ),
    CourtAmenityPreset(
      name: 'Equipment Rental',
      icon: Icons.sports_tennis_rounded,
    ),
    CourtAmenityPreset(name: 'Drinking Water', icon: Icons.water_drop_outlined),
    CourtAmenityPreset(name: 'Wi-Fi', icon: Icons.wifi_rounded),
    CourtAmenityPreset(name: 'Prayer Area', icon: Icons.nightlight_outlined),
  ];

  /// Values match `Court.surface` on the public venues query.
  static const surfaces = <CourtSurfacePreset>[
    CourtSurfacePreset(
      id: 'artificial_grass',
      label: 'Artificial',
      icon: Icons.grass_rounded,
    ),
    CourtSurfacePreset(
      id: 'natural_grass',
      label: 'Natural grass',
      icon: Icons.park_outlined,
    ),
    CourtSurfacePreset(
      id: 'hard',
      label: 'Hard court',
      icon: Icons.grid_view_rounded,
    ),
  ];

  static List<SportGame> get sports =>
      SportGame.catalog.where((s) => !s.isAll).toList(growable: false);
}

/// Mutable selection held while the sheet is open; emit via [copyWith].
class CourtFilterDraft extends Equatable {
  const CourtFilterDraft({
    this.sort = .recommended,
    this.sportIds = const [],
    this.amenities = const [],
    this.surface,
    this.areaId,
    this.minPrice = CourtFilterPresets.priceMin,
    this.maxPrice = CourtFilterPresets.priceMax,
  });

  final CourtSortOption sort;

  /// Selected games. Empty means every sport.
  final List<String> sportIds;

  /// Catalog amenity names. A venue must have all of them.
  final List<String> amenities;

  /// Court surface id, or null for any surface.
  final String? surface;
  final String? areaId;

  /// Inclusive PKR bounds for hourly rate.
  final int minPrice;
  final int maxPrice;

  bool get isFullPriceRange =>
      minPrice <= CourtFilterPresets.priceMin &&
      maxPrice >= CourtFilterPresets.priceMax;

  /// Server sort for `GET /venues`. Recommended is rating.
  String get apiSort => switch (sort) {
    .recommended => 'rating',
    .priceHighLow => 'price_desc',
    .priceLowHigh => 'price_asc',
    .newest => 'newest',
  };

  /// One selected game, for the home sport row. Several games stay on the sheet.
  String? get sportId => sportIds.length == 1 ? sportIds.first : null;

  List<String> get apiSportNames => [
    for (final id in sportIds) ?SportGame.apiName(id),
  ];

  /// `sport` when exactly one game is chosen. Older servers understand this.
  String? get apiSport =>
      apiSportNames.length == 1 ? apiSportNames.first : null;

  /// `sports` when more than one game is chosen.
  String? get apiSports =>
      apiSportNames.length > 1 ? apiSportNames.join(',') : null;

  String? get apiAmenities => amenities.isEmpty ? null : amenities.join(',');

  String? get apiSurface =>
      surface == null || surface!.trim().isEmpty ? null : surface;

  /// Omitted when the slider is still the full range.
  int? get apiMinPrice => isFullPriceRange ? null : minPrice;

  int? get apiMaxPrice => isFullPriceRange ? null : maxPrice;

  bool get isEmpty =>
      sort == .recommended &&
      sportIds.isEmpty &&
      amenities.isEmpty &&
      apiSurface == null &&
      areaId == null &&
      isFullPriceRange;

  int get activeCount {
    var n = 0;
    if (sort != .recommended) n++;
    n += sportIds.length;
    n += amenities.length;
    if (apiSurface != null) n++;
    if (areaId != null) n++;
    if (!isFullPriceRange) n++;
    return n;
  }

  RangeValues get priceRange =>
      RangeValues(minPrice.toDouble(), maxPrice.toDouble());

  CourtFilterDraft copyWith({
    CourtSortOption? sort,
    List<String>? sportIds,
    String? sportId,
    List<String>? amenities,
    String? surface,
    String? areaId,
    int? minPrice,
    int? maxPrice,
    bool clearSport = false,
    bool clearAmenities = false,
    bool clearSurface = false,
    bool clearArea = false,
  }) {
    final nextSports = clearSport
        ? const <String>[]
        : (sportIds ?? (sportId != null ? <String>[sportId] : this.sportIds));
    return CourtFilterDraft(
      sort: sort ?? this.sort,
      sportIds: nextSports,
      amenities: clearAmenities ? const [] : (amenities ?? this.amenities),
      surface: clearSurface ? null : (surface ?? this.surface),
      areaId: clearArea ? null : (areaId ?? this.areaId),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
    );
  }

  CourtFilterDraft cleared() => const CourtFilterDraft();

  CourtFilterDraft toggleSport(String id) {
    if (sportIds.contains(id)) {
      return copyWith(
        sportIds: [
          for (final sport in sportIds)
            if (sport != id) sport,
        ],
      );
    }
    return copyWith(sportIds: [...sportIds, id]);
  }

  CourtFilterDraft toggleAmenity(String name) {
    if (amenities.contains(name)) {
      return copyWith(
        amenities: [
          for (final amenity in amenities)
            if (amenity != name) amenity,
        ],
      );
    }
    return copyWith(amenities: [...amenities, name]);
  }

  CourtFilterDraft toggleSurface(String id) =>
      copyWith(surface: id, clearSurface: surface == id);

  CourtFilterDraft toggleArea(String id) =>
      copyWith(areaId: id, clearArea: areaId == id);

  CourtFilterDraft withPriceRange(RangeValues values) {
    var start = values.start.round();
    var end = values.end.round();
    if (start > end) {
      final swap = start;
      start = end;
      end = swap;
    }
    start = start.clamp(
      CourtFilterPresets.priceMin,
      CourtFilterPresets.priceMax,
    );
    end = end.clamp(CourtFilterPresets.priceMin, CourtFilterPresets.priceMax);
    return copyWith(minPrice: start, maxPrice: end);
  }

  @override
  List<Object?> get props => [
    sort,
    sportIds,
    amenities,
    surface,
    areaId,
    minPrice,
    maxPrice,
  ];
}
