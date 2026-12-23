import 'package:equatable/equatable.dart';

class BookingDispute extends Equatable {
  const BookingDispute({
    required this.id,
    required this.bookingId,
    required this.reason,
    required this.status,
    this.resolution,
  });

  factory BookingDispute.fromJson(Map<String, dynamic> json) {
    final booking = json['booking'];
    final nestedId = booking is Map ? booking['id']?.toString() : null;
    return BookingDispute(
      id: json['id']?.toString() ?? '',
      bookingId: json['bookingId']?.toString() ?? nestedId ?? '',
      reason: json['reason'] as String? ?? '',
      status: json['status'] as String? ?? 'open',
      resolution: json['resolution'] as String?,
    );
  }

  final String id;
  final String bookingId;
  final String reason;
  final String status;
  final String? resolution;

  String get statusLabel => switch (status) {
    'resolved' => 'Resolved',
    'dismissed' => 'Dismissed',
    _ => 'Open',
  };

  @override
  List<Object?> get props => [id, bookingId, reason, status, resolution];
}
