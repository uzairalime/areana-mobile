import 'package:equatable/equatable.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/utils/json_parsing.dart';
import '../../../core/utils/slot_time_format.dart';
import 'venue.dart';

/// Areana server models, mirroring user-web `lib/player-types.ts`
/// field-for-field. These are the data layer for discovery, booking
/// and detail; the existing UI models ([Venue] etc.) are filled from
/// them so current widgets keep working without invented fields.

/// Photo galleries arrive as URL strings, or as `{url}` entries on `photos`
/// when `images` is empty.
List<String> _mediaUrls(dynamic images, dynamic photos) {
  final fromImages = _stringList(images);
  if (fromImages.isNotEmpty) return fromImages;
  return _stringList(photos);
}

List<String> _stringList(dynamic value) {
  if (value is! List) return const [];
  return [
    for (final item in value)
      if (item is String && item.trim().isNotEmpty)
        item.trim()
      else if (item is Map)
        _str(item['url']).isEmpty ? _str(item['src']) : _str(item['url']),
  ].where((item) => item.isNotEmpty).toList();
}

String _str(dynamic value) => value?.toString() ?? '';

String? _cardOfferLabel(dynamic value) {
  if (value is! Map) return null;
  final label = _str(value['label']).trim();
  return label.isEmpty ? null : label;
}

/// Venue FAQ from `GET venues/:id`. Empty questions or answers are dropped.
List<AreanaVenueFaq> parseVenueFaqs(dynamic raw) {
  if (raw is! List) return const [];
  return [
    for (final item in raw)
      if (item is Map) AreanaVenueFaq.fromJson(Map<String, dynamic>.from(item)),
  ].where((faq) => faq.question.isNotEmpty && faq.answer.isNotEmpty).toList();
}

class AreanaVenueFaq extends Equatable {
  const AreanaVenueFaq({required this.question, required this.answer});

  factory AreanaVenueFaq.fromJson(Map<String, dynamic> json) {
    final question = _str(json['q']).trim();
    final answer = _str(json['a']).trim();
    return AreanaVenueFaq(
      question: question.isNotEmpty ? question : _str(json['question']).trim(),
      answer: answer.isNotEmpty ? answer : _str(json['answer']).trim(),
    );
  }

  final String question;
  final String answer;

  Map<String, dynamic> toJson() => {'q': question, 'a': answer};

  @override
  List<Object?> get props => [question, answer];
}

class AreanaVenue extends Equatable {
  const AreanaVenue({
    required this.id,
    this.slug,
    required this.name,
    required this.address,
    required this.city,
    this.phone,
    this.lat,
    this.lng,
    this.sports = const [],
    this.amenities = const [],
    this.images = const [],
    this.videos = const [],
    this.rating = 0,
    this.ratingCount = 0,
    this.fromPrice,
    this.originalFromPrice,
    this.cardOfferLabel,
    this.distanceKm,
    this.autoAccept = false,
    this.courtCount = 0,
  });

  factory AreanaVenue.fromJson(Map<String, dynamic> json) {
    final count = json['_count'];
    return AreanaVenue(
      id: _str(json['id']),
      slug: json['slug'] as String?,
      name: _str(json['name']),
      address: _str(json['address']),
      city: _str(json['city']),
      phone: json['phone'] as String?,
      lat: JsonParsing.doubleOrNull(json['lat']),
      lng: JsonParsing.doubleOrNull(json['lng']),
      sports: _stringList(json['sports']),
      amenities: _stringList(json['amenities']),
      images: _mediaUrls(json['images'], json['photos']),
      videos: _stringList(json['videos']),
      rating: JsonParsing.doubleOrNull(json['rating']) ?? 0,
      ratingCount: JsonParsing.intValue(json['ratingCount']),
      fromPrice: JsonParsing.doubleOrNull(json['fromPrice']),
      originalFromPrice: JsonParsing.doubleOrNull(json['originalFromPrice']),
      cardOfferLabel: _cardOfferLabel(json['cardOffer']),
      distanceKm: JsonParsing.doubleOrNull(json['distanceKm']),
      autoAccept: json['autoAccept'] as bool? ?? false,
      courtCount: count is Map ? JsonParsing.intValue(count['courts']) : 0,
    );
  }

  final String id;
  final String? slug;
  final String name;
  final String address;
  final String city;
  final String? phone;
  final double? lat;
  final double? lng;
  final List<String> sports;
  final List<String> amenities;
  final List<String> images;
  final List<String> videos;
  final double rating;
  final int ratingCount;
  final double? fromPrice;
  final double? originalFromPrice;
  final String? cardOfferLabel;
  final double? distanceKm;
  final bool autoAccept;
  final int courtCount;

  String get location => city.isEmpty ? address : '$address, $city';

  /// Adapter for the existing venue UI (cards, map, detail header).
  /// Every field comes from the server row; nothing is invented.
  Venue toVenue() => Venue(
    id: id,
    slug: slug,
    name: name,
    sport: sports.isNotEmpty ? sports.first : '',
    location: location,
    priceFrom: fromPrice?.toInt() ?? 0,
    amenities: amenities,
    nextSlot: '',
    heroColor: AppColors.primary,
    rating: rating,
    reviewCount: ratingCount,
    courtsLabel: courtCount > 0 ? '$courtCount courts' : '',
    latitude: lat ?? 0,
    longitude: lng ?? 0,
    imageUrls: images,
    videoUrls: videos,
    offerBadge: cardOfferLabel ?? '',
    originalPriceFrom: originalFromPrice?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'slug': slug,
    'name': name,
    'address': address,
    'city': city,
    'phone': phone,
    'lat': lat,
    'lng': lng,
    'sports': sports,
    'amenities': amenities,
    'images': images,
    'videos': videos,
    'rating': rating,
    'ratingCount': ratingCount,
    'fromPrice': fromPrice,
    'distanceKm': distanceKm,
    'autoAccept': autoAccept,
  };

  @override
  List<Object?> get props => [id, name, address, city, rating, fromPrice];
}

class AreanaCourt extends Equatable {
  const AreanaCourt({
    required this.id,
    required this.venueId,
    required this.name,
    required this.sport,
    this.size,
    this.surface,
    this.indoor = false,
    this.pricePerHour = 0,
    this.openMinutes = 0,
    this.closeMinutes = 0,
    this.slotMinutes = 60,
    this.images = const [],
  });

  factory AreanaCourt.fromJson(Map<String, dynamic> json) {
    return AreanaCourt(
      id: _str(json['id']),
      venueId: _str(json['venueId']),
      name: _str(json['name']),
      sport: _str(json['sport']),
      size: json['size'] as String?,
      surface: json['surface'] as String?,
      indoor: json['indoor'] as bool? ?? false,
      pricePerHour: JsonParsing.intValue(json['pricePerHour']),
      openMinutes: JsonParsing.intValue(json['openMinutes']),
      closeMinutes: JsonParsing.intValue(json['closeMinutes']),
      slotMinutes: JsonParsing.intValue(json['slotMinutes'], 60),
      images: _mediaUrls(json['images'], json['photos']),
    );
  }

  final String id;
  final String venueId;
  final String name;
  final String sport;
  final String? size;
  final String? surface;
  final bool indoor;
  final int pricePerHour;
  final int openMinutes;
  final int closeMinutes;
  final int slotMinutes;
  final List<String> images;

  String get specLine {
    final parts = <String>[sport];
    if (size != null && size!.isNotEmpty) parts.add(size!);
    if (surface != null && surface!.isNotEmpty) parts.add(surface!);
    parts.add(indoor ? 'Indoor' : 'Outdoor');
    return parts.join(' · ');
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'venueId': venueId,
    'name': name,
    'sport': sport,
    'size': size,
    'surface': surface,
    'indoor': indoor,
    'pricePerHour': pricePerHour,
    'openMinutes': openMinutes,
    'closeMinutes': closeMinutes,
    'slotMinutes': slotMinutes,
    'images': images,
  };

  @override
  List<Object?> get props => [id, venueId, name, sport, pricePerHour];
}

class AreanaCourtListItem extends Equatable {
  const AreanaCourtListItem({
    required this.court,
    required this.venueId,
    required this.venueName,
    required this.venueCity,
    required this.venueAddress,
    this.venueLat,
    this.venueLng,
    this.venueRating = 0,
    this.venueRatingCount = 0,
    this.venueImages = const [],
    this.venueVideos = const [],
    this.distanceKm,
  });

  factory AreanaCourtListItem.fromJson(Map<String, dynamic> json) {
    final venue = json['venue'];
    final venueMap = venue is Map ? Map<String, dynamic>.from(venue) : const {};
    return AreanaCourtListItem(
      court: AreanaCourt.fromJson(json),
      venueId: _str(venueMap['id']),
      venueName: _str(venueMap['name']),
      venueCity: _str(venueMap['city']),
      venueAddress: _str(venueMap['address']),
      venueLat: JsonParsing.doubleOrNull(venueMap['lat']),
      venueLng: JsonParsing.doubleOrNull(venueMap['lng']),
      venueRating: JsonParsing.doubleOrNull(venueMap['rating']) ?? 0,
      venueRatingCount: JsonParsing.intValue(venueMap['ratingCount']),
      venueImages: _mediaUrls(venueMap['images'], venueMap['photos']),
      venueVideos: _stringList(venueMap['videos']),
      distanceKm: JsonParsing.doubleOrNull(json['distanceKm']),
    );
  }

  final AreanaCourt court;
  final String venueId;
  final String venueName;
  final String venueCity;
  final String venueAddress;
  final double? venueLat;
  final double? venueLng;
  final double venueRating;
  final int venueRatingCount;
  final List<String> venueImages;
  final List<String> venueVideos;
  final double? distanceKm;

  /// Venue row for the existing booking flow, filled from the court
  /// list item's venue fields. The booking flow itself (section 2)
  /// preselects this court by id.
  Venue toVenue() => Venue(
    id: venueId,
    name: venueName,
    sport: court.sport,
    location: venueCity.isEmpty ? venueAddress : '$venueAddress, $venueCity',
    priceFrom: court.pricePerHour,
    amenities: const [],
    nextSlot: '',
    heroColor: AppColors.primary,
    rating: venueRating,
    reviewCount: venueRatingCount,
    latitude: venueLat ?? 0,
    longitude: venueLng ?? 0,
    imageUrls: venueImages,
    videoUrls: venueVideos,
  );

  @override
  List<Object?> get props => [court, venueId, venueName];
}

class AreanaVenueDetail extends Equatable {
  const AreanaVenueDetail({
    required this.venue,
    this.maxAdvanceDays,
    this.minAdvanceMinutes,
    this.courts = const [],
    this.faqs = const [],
    this.liveOffer,
    this.liveOffers = const [],
  });

  factory AreanaVenueDetail.fromJson(Map<String, dynamic> json) {
    return AreanaVenueDetail(
      venue: AreanaVenue.fromJson(json),
      maxAdvanceDays: JsonParsing.doubleOrNull(json['maxAdvanceDays'])?.toInt(),
      minAdvanceMinutes: JsonParsing.doubleOrNull(json['minAdvanceMinutes'])
          ?.toInt(),
      courts: (json['courts'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => AreanaCourt.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      faqs: parseVenueFaqs(json['faqs']),
      liveOffer: json['liveOffer'] is Map
          ? AreanaOffer.fromJson(
              Map<String, dynamic>.from(json['liveOffer'] as Map),
            )
          : null,
      liveOffers: _parseLiveOffers(json['liveOffers'], json['liveOffer']),
    );
  }

  final AreanaVenue venue;
  final int? maxAdvanceDays;
  final int? minAdvanceMinutes;
  final List<AreanaCourt> courts;
  final List<AreanaVenueFaq> faqs;
  final AreanaOffer? liveOffer;
  final List<AreanaOffer> liveOffers;

  /// Offers to show on venue detail. Falls back to the headline when the
  /// API has not sent the full list yet.
  List<AreanaOffer> get visibleOffers =>
      liveOffers.isNotEmpty ? liveOffers : [?liveOffer];

  @override
  List<Object?> get props => [venue, courts, faqs, liveOffer, liveOffers];
}

List<AreanaOffer> _parseLiveOffers(dynamic raw, dynamic headline) {
  final parsed = <AreanaOffer>[
    if (raw is List)
      for (final item in raw)
        if (item is Map) AreanaOffer.fromJson(Map<String, dynamic>.from(item)),
  ];
  if (parsed.isNotEmpty) return parsed;
  if (headline is Map) {
    return [AreanaOffer.fromJson(Map<String, dynamic>.from(headline))];
  }
  return const [];
}

class AreanaCourtDetail extends Equatable {
  const AreanaCourtDetail({
    required this.court,
    required this.venueId,
    required this.venueName,
    required this.venueCity,
    required this.venueAddress,
    this.venueLat,
    this.venueLng,
    this.venueRating = 0,
    this.venueRatingCount = 0,
    this.venueImages = const [],
    this.venueVideos = const [],
    this.venueAmenities = const [],
    this.maxAdvanceDays = 0,
    this.minAdvanceMinutes = 0,
  });

  factory AreanaCourtDetail.fromJson(Map<String, dynamic> json) {
    final venue = json['venue'];
    final venueMap = venue is Map ? Map<String, dynamic>.from(venue) : const {};
    return AreanaCourtDetail(
      court: AreanaCourt.fromJson(json),
      venueId: _str(venueMap['id']),
      venueName: _str(venueMap['name']),
      venueCity: _str(venueMap['city']),
      venueAddress: _str(venueMap['address']),
      venueLat: JsonParsing.doubleOrNull(venueMap['lat']),
      venueLng: JsonParsing.doubleOrNull(venueMap['lng']),
      venueRating: JsonParsing.doubleOrNull(venueMap['rating']) ?? 0,
      venueRatingCount: JsonParsing.intValue(venueMap['ratingCount']),
      venueImages: _mediaUrls(venueMap['images'], venueMap['photos']),
      venueVideos: _stringList(venueMap['videos']),
      venueAmenities: _stringList(venueMap['amenities']),
      maxAdvanceDays: JsonParsing.intValue(venueMap['maxAdvanceDays']),
      minAdvanceMinutes: JsonParsing.intValue(venueMap['minAdvanceMinutes']),
    );
  }

  final AreanaCourt court;
  final String venueId;
  final String venueName;
  final String venueCity;
  final String venueAddress;
  final double? venueLat;
  final double? venueLng;
  final double venueRating;
  final int venueRatingCount;
  final List<String> venueImages;
  final List<String> venueVideos;
  final List<String> venueAmenities;
  final int maxAdvanceDays;
  final int minAdvanceMinutes;

  @override
  List<Object?> get props => [court, venueId, venueName];
}

class AreanaOffer extends Equatable {
  const AreanaOffer({
    required this.id,
    required this.venueId,
    required this.title,
    required this.label,
    this.kind = 'percent',
    this.normalValue = 0,
    this.peakValue = 0,
    this.endsAt,
    this.openUntilStopped = false,
    this.venueName,
    this.city,
    this.image,
  });

  factory AreanaOffer.fromJson(Map<String, dynamic> json) {
    return AreanaOffer(
      id: json['id']?.toString() ?? '',
      venueId: json['venueId']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      label: json['label'] as String? ?? '',
      kind: json['kind'] as String? ?? 'percent',
      normalValue: JsonParsing.doubleValue(json['normalValue']),
      peakValue: JsonParsing.doubleValue(json['peakValue']),
      endsAt: json['endsAt'] as String?,
      openUntilStopped:
          json['openUntilStopped'] as bool? ?? json['endsAt'] == null,
      venueName: json['venueName'] as String?,
      city: json['city'] as String?,
      image: json['image'] as String?,
    );
  }

  final String id;
  final String venueId;
  final String title;
  final String label;
  final String kind;
  final double normalValue;
  final double peakValue;
  final String? endsAt;
  final bool openUntilStopped;
  final String? venueName;
  final String? city;
  final String? image;

  bool get peakDiffers => peakValue != normalValue;

  String get validityLabel {
    if (openUntilStopped || endsAt == null || endsAt!.isEmpty) return 'Ongoing';
    final parsed = DateTime.tryParse(endsAt!);
    if (parsed == null) return 'Ongoing';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return 'Valid till ${parsed.day} ${months[parsed.month - 1]}';
  }

  @override
  List<Object?> get props => [id, venueId, title, label, endsAt];
}

class AvailabilitySlot extends Equatable {
  const AvailabilitySlot({
    required this.startMinutes,
    required this.endMinutes,
    required this.available,
    required this.price,
    this.originalPrice,
    this.offerTitle,
    this.peak = false,
    this.deal = false,
    this.reason,
  });

  factory AvailabilitySlot.fromJson(Map<String, dynamic> json) {
    return AvailabilitySlot(
      startMinutes: JsonParsing.intValue(json['startMinutes']),
      endMinutes: JsonParsing.intValue(json['endMinutes']),
      available: json['available'] as bool? ?? false,
      price: JsonParsing.intValue(json['price']),
      originalPrice: JsonParsing.intOrNull(json['originalPrice']),
      offerTitle: json['offerTitle'] as String?,
      peak: json['peak'] as bool? ?? false,
      deal: json['deal'] as bool? ?? false,
      reason: json['reason'] as String?,
    );
  }

  final int startMinutes;
  final int endMinutes;
  final bool available;
  final int price;
  final int? originalPrice;
  final String? offerTitle;
  final bool peak;
  final bool deal;

  /// Server reason only; never invented by the UI.
  final String? reason;

  String get label => SlotTimeFormat.range24(startMinutes, endMinutes);

  /// Compact chip label, e.g. 60 -> "1:00 AM". Overnight starts add +1.
  String get startClockLabel {
    final clock = SlotTimeFormat.clock12(startMinutes);
    return startMinutes >= 1440 ? '$clock +1' : clock;
  }

  bool get overnight => startMinutes >= 1440 || endMinutes > 1440;

  String get unavailableLabel => switch (reason) {
    'booked' => 'Booked',
    'past' => 'Past',
    'too_late' => 'Too late to book',
    'not_open_yet' => 'Not open yet',
    'blocked' => 'Unavailable',
    _ => available ? 'Available' : 'Unavailable',
  };

  @override
  List<Object?> get props => [
    startMinutes,
    endMinutes,
    available,
    price,
    originalPrice,
    offerTitle,
  ];
}

class AvailabilityResponse extends Equatable {
  const AvailabilityResponse({
    required this.courtId,
    required this.venueId,
    required this.date,
    this.currency = 'PKR',
    this.slotMinutes = 60,
    this.slots = const [],
  });

  factory AvailabilityResponse.fromJson(Map<String, dynamic> json) {
    return AvailabilityResponse(
      courtId: _str(json['courtId']),
      venueId: _str(json['venueId']),
      date: _str(json['date']),
      currency: _str(json['currency']).isEmpty ? 'PKR' : _str(json['currency']),
      slotMinutes: JsonParsing.intValue(json['slotMinutes'], 60),
      slots: (json['slots'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => AvailabilitySlot.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  final String courtId;
  final String venueId;
  final String date;
  final String currency;
  final int slotMinutes;
  final List<AvailabilitySlot> slots;

  @override
  List<Object?> get props => [courtId, date, slots];
}

class AreanaReview extends Equatable {
  const AreanaReview({
    required this.id,
    required this.rating,
    this.comment,
    this.ownerReply,
    required this.createdAt,
    required this.userName,
    this.source = 'sportivo',
    this.mapsUri,
    this.authorPhotoUrl,
  });

  factory AreanaReview.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    final userMap = user is Map ? Map<String, dynamic>.from(user) : const {};
    return AreanaReview(
      id: _str(json['id']),
      rating: JsonParsing.intValue(json['rating']),
      comment: json['comment'] as String?,
      ownerReply: json['ownerReply'] as String?,
      createdAt: _str(json['createdAt']),
      userName: _str(userMap['name']),
      source: _str(json['source']).isEmpty ? 'sportivo' : _str(json['source']),
      mapsUri: _str(json['mapsUri']).isEmpty ? null : _str(json['mapsUri']),
      authorPhotoUrl: _str(json['authorPhotoUrl']).isEmpty
          ? null
          : _str(json['authorPhotoUrl']),
    );
  }

  final String id;
  final int rating;
  final String? comment;
  final String? ownerReply;
  final String createdAt;
  final String userName;
  final String source;
  final String? mapsUri;
  final String? authorPhotoUrl;

  bool get isGoogle => source == 'google';

  @override
  List<Object?> get props => [id, rating, createdAt, source, mapsUri];
}

class AreanaBanner extends Equatable {
  const AreanaBanner({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.linkUrl,
    this.city,
  });

  factory AreanaBanner.fromJson(Map<String, dynamic> json) {
    return AreanaBanner(
      id: _str(json['id']),
      title: _str(json['title']),
      imageUrl: _str(json['imageUrl']),
      linkUrl: json['linkUrl'] as String?,
      city: json['city'] as String?,
    );
  }

  final String id;
  final String title;
  final String imageUrl;
  final String? linkUrl;
  final String? city;

  @override
  List<Object?> get props => [id, title, imageUrl];
}

class SlotSearchCourt extends Equatable {
  const SlotSearchCourt({required this.court, this.availableSlots = const []});

  factory SlotSearchCourt.fromJson(Map<String, dynamic> json) {
    return SlotSearchCourt(
      court: AreanaCourt.fromJson(json),
      availableSlots: (json['availableSlots'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => AvailabilitySlot.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  final AreanaCourt court;
  final List<AvailabilitySlot> availableSlots;

  @override
  List<Object?> get props => [court, availableSlots];
}

class SlotSearchResult extends Equatable {
  const SlotSearchResult({
    required this.venueId,
    required this.venueName,
    required this.venueAddress,
    required this.venueCity,
    required this.venueRating,
    required this.venueImages,
    this.courts = const [],
  });

  factory SlotSearchResult.fromJson(Map<String, dynamic> json) {
    final venue = json['venue'];
    final venueMap = venue is Map ? Map<String, dynamic>.from(venue) : const {};
    return SlotSearchResult(
      venueId: _str(venueMap['id']),
      venueName: _str(venueMap['name']),
      venueAddress: _str(venueMap['address']),
      venueCity: _str(venueMap['city']),
      venueRating: JsonParsing.doubleOrNull(venueMap['rating']) ?? 0,
      venueImages: _mediaUrls(venueMap['images'], venueMap['photos']),
      courts: (json['courts'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((e) => SlotSearchCourt.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  final String venueId;
  final String venueName;
  final String venueAddress;
  final String venueCity;
  final double venueRating;
  final List<String> venueImages;
  final List<SlotSearchCourt> courts;

  @override
  List<Object?> get props => [venueId, venueName, courts];
}
