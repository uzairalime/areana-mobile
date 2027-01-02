import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/consts/app_colors.dart';
import '../../../core/utils/json_parsing.dart';
import '../../../core/utils/player_date_format.dart';
import '../../../core/utils/slot_time_format.dart';
import '../../booking/model/areana_booking.dart';
import '../../home/model/venue.dart';
import 'booking_review_status.dart';

/// Upcoming tab: [confirmed], [pending]
/// Past tab: [completed], [cancelled], [noShow]
enum UserBookingStatus { confirmed, pending, completed, cancelled, noShow }

extension UserBookingStatusX on UserBookingStatus {
  String get label => switch (this) {
    .confirmed => 'Confirmed',
    .pending => 'Pending',
    .completed => 'Completed',
    .cancelled => 'Cancelled',
    .noShow => 'No show',
  };

  static UserBookingStatus fromJson(String? raw) => switch (raw) {
    'pending' => .pending,
    'completed' => .completed,
    'cancelled' => .cancelled,
    'no_show' => .noShow,
    'confirmed' || 'upcoming' => .confirmed,
    _ => .confirmed,
  };

  String get apiValue => switch (this) {
    .confirmed => 'confirmed',
    .pending => 'pending',
    .completed => 'completed',
    .cancelled => 'cancelled',
    .noShow => 'no_show',
  };

  bool get isUpcomingTab => this == .confirmed || this == .pending;

  bool get isPastTab =>
      this == .completed || this == .cancelled || this == .noShow;
}

/// Player booking, mirroring user-web `PlayerBooking`.
/// UI labels are derived from the server fields, never invented.
class UserBooking extends Equatable {
  const UserBooking({
    required this.id,
    required this.code,
    required this.venueId,
    required this.venueName,
    required this.sport,
    required this.location,
    required this.dateLabel,
    required this.timeLabel,
    required this.courtLabel,
    required this.durationLabel,
    required this.amountDue,
    required this.status,
    required this.heroColor,
    required this.occurredAt,
    this.payAtGround = true,
    this.imageUrl = '',
    this.reviewStatus = .none,
    this.courtId = '',
    this.shareCode,
    this.hasReviewed = false,
    this.venueLat,
    this.venueLng,
    this.participantCount = 0,
    this.gamePostId,
    this.expiresAt,
    this.cancelReason,
    this.slotStartMinutes,
    this.slotEndMinutes,
  });

  factory UserBooking.fromJson(Map<String, dynamic> json) {
    final venue = json['venue'];
    final venueMap = venue is Map ? Map<String, dynamic>.from(venue) : const {};
    final court = json['court'];
    final courtMap = court is Map ? Map<String, dynamic>.from(court) : const {};
    final gamePost = json['gamePost'];
    final gameMap = gamePost is Map
        ? Map<String, dynamic>.from(gamePost)
        : const {};
    final images = venueMap['images'];
    final imageList = images is List
        ? images.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final date = json['date']?.toString() ?? '';
    final start = JsonParsing.intValue(json['startMinutes']);
    final end = JsonParsing.intValue(json['endMinutes'], start);
    final count = json['_count'];
    final countMap = count is Map ? Map<String, dynamic>.from(count) : const {};
    final occurred = _occurredAt(date, start);
    final hasReviewed = json['hasReviewed'] == true;
    return UserBooking(
      id: json['id']?.toString() ?? '',
      code: json['checkInCode']?.toString() ?? '',
      venueId: json['venueId']?.toString() ?? '',
      venueName: venueMap['name']?.toString() ?? '',
      sport: courtMap['sport']?.toString() ?? '',
      location: [
        venueMap['address']?.toString() ?? '',
        venueMap['city']?.toString() ?? '',
      ].where((e) => e.isNotEmpty).join(', '),
      dateLabel: date,
      timeLabel: SlotTimeFormat.range24(start, end),
      courtLabel: courtMap['name']?.toString() ?? '',
      durationLabel: '${end - start} min',
      amountDue: JsonParsing.intValue(json['totalPrice']),
      payAtGround: true,
      status: UserBookingStatusX.fromJson(json['status'] as String?),
      heroColor: AppColors.primary,
      imageUrl: imageList.isEmpty ? '' : imageList.first,
      reviewStatus: hasReviewed ? BookingReviewStatus.recommended : .none,
      occurredAt: occurred,
      courtId: json['courtId']?.toString() ?? '',
      shareCode: json['shareCode'] as String?,
      hasReviewed: hasReviewed,
      venueLat: JsonParsing.doubleOrNull(venueMap['lat']),
      venueLng: JsonParsing.doubleOrNull(venueMap['lng']),
      participantCount: JsonParsing.intValue(countMap['participants']),
      gamePostId: gameMap['id']?.toString(),
      expiresAt: json['expiresAt'] as String?,
      cancelReason: (json['cancelReason'] as String?)?.trim(),
      slotStartMinutes: start,
      slotEndMinutes: end,
    );
  }

  /// Optimistic row so Bookings can show the court immediately after
  /// confirm, without waiting for `GET /bookings/me` to catch up.
  factory UserBooking.fromConfirmation(
    BookingConfirmation confirmation, {
    Venue? venue,
  }) {
    final venueName = confirmation.venueName.isNotEmpty
        ? confirmation.venueName
        : (venue?.name ?? '');
    final sport = confirmation.sport.isNotEmpty
        ? confirmation.sport
        : (venue?.sport ?? '');
    final location = confirmation.location.isNotEmpty
        ? confirmation.location
        : (venue?.location ?? '');
    return UserBooking(
      id: confirmation.id,
      code: confirmation.checkInCode,
      venueId: confirmation.venueId,
      venueName: venueName,
      sport: sport,
      location: location,
      dateLabel: confirmation.date,
      timeLabel: confirmation.timeLabel,
      courtLabel: confirmation.courtLabel,
      durationLabel: confirmation.durationLabel,
      amountDue: confirmation.amountDue,
      payAtGround: confirmation.payAtGround,
      status: UserBookingStatusX.fromJson(confirmation.status),
      heroColor: venue?.heroColor ?? AppColors.primary,
      imageUrl: venue?.coverUrl ?? '',
      occurredAt: _occurredAt(confirmation.date, confirmation.startMinutes),
      courtId: confirmation.courtId,
      shareCode: confirmation.shareCode.isEmpty ? null : confirmation.shareCode,
      expiresAt: confirmation.expiresAt,
      slotStartMinutes: confirmation.startMinutes,
      slotEndMinutes: confirmation.endMinutes,
    );
  }

  final String id;
  final String code;
  final String venueId;
  final String venueName;
  final String sport;
  final String location;
  final String dateLabel;
  final String timeLabel;
  final String courtLabel;
  final String durationLabel;
  final int amountDue;
  final bool payAtGround;
  final UserBookingStatus status;
  final Color heroColor;
  final String imageUrl;
  final BookingReviewStatus reviewStatus;
  final DateTime occurredAt;
  final String courtId;
  final String? shareCode;
  final bool hasReviewed;
  final double? venueLat;
  final double? venueLng;
  final int participantCount;
  final String? gamePostId;
  final String? expiresAt;
  final String? cancelReason;

  /// Server start/end minutes from play-day midnight. Overnight values
  /// stay above 1440 so Update slot can restore the same start.
  final int? slotStartMinutes;
  final int? slotEndMinutes;

  bool get isUpcoming => status.isUpcomingTab;
  bool get isPast => status.isPastTab;

  static DateTime _occurredAt(String date, int startMinutes) {
    // Prisma DATE fields may arrive as an ISO timestamp. Keep the venue's
    // calendar date and apply its local slot time without timezone conversion.
    final calendarDate = DateTime.tryParse(
      date.length >= 10 ? date.substring(0, 10) : date,
    );
    if (calendarDate == null) return DateTime.now();
    return DateTime(
      calendarDate.year,
      calendarDate.month,
      calendarDate.day,
    ).add(Duration(minutes: startMinutes));
  }

  /// Review after the arena confirms and the slot has ended, or after
  /// the owner marks the booking complete. One review per booking.
  bool get canAddReview =>
      !hasReviewed &&
      (status == .completed || (status == .confirmed && slotHasEnded));

  bool get isReviewed =>
      hasReviewed && (status == .completed || status == .confirmed);

  /// True once the play slot end has passed in local time.
  bool get slotHasEnded {
    final end = slotEndMinutes;
    if (end == null) return occurredAt.isBefore(DateTime.now());
    final parsed = DateTime.tryParse(calendarDate);
    if (parsed == null) return occurredAt.isBefore(DateTime.now());
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
    ).add(Duration(minutes: end)).isBefore(DateTime.now());
  }

  /// Confirmed / pending can reschedule or cancel.
  /// Pending moves immediately. Confirmed sends a request.
  bool get canModify => status == .confirmed || status == .pending;

  /// Calendar day the server stored, `YYYY-MM-DD`.
  String get calendarDate {
    final raw = dateLabel.trim();
    return raw.length >= 10 ? raw.substring(0, 10) : raw;
  }

  /// Play-day start minutes. Prefers the server value so overnight
  /// starts (1500 = 1:00 AM next day) are not collapsed to 60.
  int? get startMinutes {
    if (slotStartMinutes != null) return slotStartMinutes;
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(timeLabel);
    if (match == null) return null;
    final hour = int.tryParse(match.group(1)!);
    final minute = int.tryParse(match.group(2)!);
    if (hour == null || minute == null || hour > 23 || minute > 59) {
      return null;
    }
    return hour * 60 + minute;
  }

  /// Length of the booked slot. The update request keeps this duration.
  int get durationMinutes {
    final storedStart = slotStartMinutes;
    final storedEnd = slotEndMinutes;
    if (storedStart != null && storedEnd != null && storedEnd > storedStart) {
      return storedEnd - storedStart;
    }
    final clocks = RegExp(r'(\d{1,2}):(\d{2})').allMatches(timeLabel).toList();
    if (clocks.length >= 2) {
      int? minutes(RegExpMatch match) {
        final hour = int.tryParse(match.group(1)!);
        final minute = int.tryParse(match.group(2)!);
        if (hour == null || minute == null) return null;
        return hour * 60 + minute;
      }

      final start = minutes(clocks[0]);
      final end = minutes(clocks[1]);
      if (start != null && end != null) {
        var length = end - start;
        if (length <= 0) length += 1440;
        if (length > 0) return length;
      }
    }
    final digits = RegExp(r'(\d+)').firstMatch(durationLabel);
    return int.tryParse(digits?.group(1) ?? '') ?? 60;
  }

  String get displayDate => PlayerDateFormat.card(occurredAt);

  String get scheduleLine => '$displayDate · $timeLabel';

  int get year => occurredAt.year;

  bool get hasCoordinates => venueLat != null && venueLng != null;

  /// Venue row for rebook / map, filled from this booking's venue.
  Venue toVenue() => Venue(
    id: venueId,
    name: venueName,
    sport: sport,
    location: location,
    priceFrom: 0,
    amenities: const [],
    nextSlot: '',
    heroColor: AppColors.primary,
    latitude: venueLat ?? 0,
    longitude: venueLng ?? 0,
    imageUrls: imageUrl.isEmpty ? const [] : [imageUrl],
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'checkInCode': code,
    'venueId': venueId,
    'venueName': venueName,
    'sport': sport,
    'location': location,
    'date': dateLabel,
    'time': timeLabel,
    'court': courtLabel,
    'amountDue': amountDue,
    'status': status.apiValue,
    'reviewStatus': reviewStatus.apiValue,
  };

  UserBooking copyWith({
    String? id,
    String? code,
    String? venueId,
    String? venueName,
    String? sport,
    String? location,
    String? dateLabel,
    String? timeLabel,
    String? courtLabel,
    String? durationLabel,
    int? amountDue,
    bool? payAtGround,
    UserBookingStatus? status,
    Color? heroColor,
    String? imageUrl,
    BookingReviewStatus? reviewStatus,
    DateTime? occurredAt,
    String? courtId,
    String? shareCode,
    bool? hasReviewed,
    double? venueLat,
    double? venueLng,
    int? participantCount,
    String? gamePostId,
    String? expiresAt,
    String? cancelReason,
    int? slotStartMinutes,
    int? slotEndMinutes,
  }) {
    return UserBooking(
      id: id ?? this.id,
      code: code ?? this.code,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      sport: sport ?? this.sport,
      location: location ?? this.location,
      dateLabel: dateLabel ?? this.dateLabel,
      timeLabel: timeLabel ?? this.timeLabel,
      courtLabel: courtLabel ?? this.courtLabel,
      durationLabel: durationLabel ?? this.durationLabel,
      amountDue: amountDue ?? this.amountDue,
      payAtGround: payAtGround ?? this.payAtGround,
      status: status ?? this.status,
      heroColor: heroColor ?? this.heroColor,
      imageUrl: imageUrl ?? this.imageUrl,
      reviewStatus: reviewStatus ?? this.reviewStatus,
      occurredAt: occurredAt ?? this.occurredAt,
      courtId: courtId ?? this.courtId,
      shareCode: shareCode ?? this.shareCode,
      hasReviewed: hasReviewed ?? this.hasReviewed,
      venueLat: venueLat ?? this.venueLat,
      venueLng: venueLng ?? this.venueLng,
      participantCount: participantCount ?? this.participantCount,
      gamePostId: gamePostId ?? this.gamePostId,
      expiresAt: expiresAt ?? this.expiresAt,
      cancelReason: cancelReason ?? this.cancelReason,
      slotStartMinutes: slotStartMinutes ?? this.slotStartMinutes,
      slotEndMinutes: slotEndMinutes ?? this.slotEndMinutes,
    );
  }

  @override
  List<Object?> get props => [
    id,
    code,
    status,
    dateLabel,
    timeLabel,
    reviewStatus,
    occurredAt,
  ];
}

class PastBookingYearGroup extends Equatable {
  const PastBookingYearGroup({required this.year, required this.bookings});

  final int year;
  final List<UserBooking> bookings;

  @override
  List<Object?> get props => [year, bookings];
}
