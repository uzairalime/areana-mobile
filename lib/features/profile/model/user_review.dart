import 'package:equatable/equatable.dart';

import '../../../core/utils/json_parsing.dart';

class UserReview extends Equatable {
  const UserReview({
    required this.id,
    required this.venueId,
    required this.venueName,
    required this.dateLabel,
    required this.body,
    this.rating = 0,
    this.recommended = true,
    this.pending = false,
    this.promptTitle = '',
    this.promptBody = '',
  });

  factory UserReview.fromJson(Map<String, dynamic> json) {
    final venue = json['venue'];
    final nestedName = venue is Map ? venue['name'] as String? : null;
    return UserReview(
      id: json['id']?.toString() ?? '',
      venueId:
          json['venueId']?.toString() ?? json['venue_id']?.toString() ?? '',
      venueName:
          json['venueName'] as String? ??
          json['venue_name'] as String? ??
          nestedName ??
          '',
      dateLabel:
          json['dateLabel'] as String? ??
          json['date_label'] as String? ??
          _dateLabel(json['date'] ?? json['createdAt']),
      body: json['comment'] as String? ?? json['body'] as String? ?? '',
      rating: JsonParsing.intValue(json['rating']),
      recommended: json['recommended'] as bool? ?? true,
      pending: json['pending'] as bool? ?? false,
      promptTitle: json['prompt_title'] as String? ?? '',
      promptBody: json['prompt_body'] as String? ?? '',
    );
  }

  static String _dateLabel(Object? raw) {
    if (raw is! String || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw.length >= 10 ? raw.substring(0, 10) : raw;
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
    return '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
  }

  final String id;
  final String venueId;
  final String venueName;
  final String dateLabel;
  final String body;

  /// 1–5 star score; `0` when not set (pending prompts).
  final int rating;
  final bool recommended;
  final bool pending;
  final String promptTitle;
  final String promptBody;

  /// Clamped display score for star UI.
  int get displayRating => rating.clamp(0, 5);

  Map<String, dynamic> toJson() => {
    'id': id,
    'venue_id': venueId,
    'venue_name': venueName,
    'date_label': dateLabel,
    'body': body,
    'rating': rating,
    'recommended': recommended,
    'pending': pending,
    'prompt_title': promptTitle,
    'prompt_body': promptBody,
  };

  @override
  List<Object?> get props => [
    id,
    venueId,
    venueName,
    dateLabel,
    body,
    rating,
    recommended,
    pending,
  ];
}
