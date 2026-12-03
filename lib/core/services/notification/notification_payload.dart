import 'dart:convert';

import '../../../features/notifications/model/notification_type.dart';

/// Wire format stored in the local notification `payload`.
///
/// When push/API arrives, map server fields into this once:
/// `type` → [NotificationType], `link` → deep link, `id` → server id.
class NotificationPayload {
  const NotificationPayload({required this.type, this.link = '', this.id = ''});

  factory NotificationPayload.fromJson(Map<String, dynamic> json) {
    return NotificationPayload(
      type: NotificationTypeX.fromJson(json['type'] as String?),
      link: json['link'] as String? ?? json['url'] as String? ?? '',
      id: json['id']?.toString() ?? '',
    );
  }

  /// Accepts either our JSON payload or a bare deep-link path/URL.
  factory NotificationPayload.parse(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) {
      return const NotificationPayload(type: .booking);
    }
    if (value.startsWith('{')) {
      try {
        final map = jsonDecode(value);
        if (map is Map) {
          return NotificationPayload.fromJson(Map<String, dynamic>.from(map));
        }
      } catch (_) {
        // Fall through to treat as deep link.
      }
    }
    return NotificationPayload(type: .booking, link: value);
  }

  /// Build from a future FCM / API data map (same keys ReelStay uses).
  factory NotificationPayload.fromRemoteData(Map<String, dynamic> data) {
    return NotificationPayload(
      type: NotificationTypeX.fromJson(data['type'] as String?),
      link: linkForNotificationData(data),
      id: data['id']?.toString() ?? data['notification_id']?.toString() ?? '',
    );
  }

  final NotificationType type;
  final String link;
  final String id;

  Map<String, dynamic> toJson() => {
    'type': type.apiValue,
    'link': link,
    'id': id,
  };

  String encode() => jsonEncode(toJson());
}

/// Inbox and push links. A booking id opens that booking, not the list.
String linkForNotificationData(Map<String, dynamic> data, {String? link}) {
  final bookingId =
      (data['bookingId'] ?? data['booking_id'])?.toString().trim() ?? '';
  var resolved =
      (link ?? data['link'] ?? data['url'] ?? data['deep_link'])
          ?.toString()
          .trim() ??
      '';
  if (bookingId.isNotEmpty && _shouldOpenBooking(resolved, data)) {
    if (!resolved.contains('/bookings/$bookingId') &&
        !resolved.contains('/bookings/detail/$bookingId')) {
      resolved = '/bookings/$bookingId';
    }
  }
  if (resolved.isEmpty) {
    final conversationId = data['conversationId']?.toString() ?? '';
    if (conversationId.isNotEmpty) return '/chat/$conversationId';
  }
  return resolved;
}

bool _shouldOpenBooking(String link, Map<String, dynamic> data) {
  final type = data['type']?.toString() ?? '';
  if (type.startsWith('booking') || type.startsWith('reschedule')) return true;
  if (link.isEmpty || link == '/bookings') return true;
  final path = link.startsWith('http') ? (Uri.tryParse(link)?.path ?? link) : link;
  return path == '/bookings' || path.endsWith('/bookings');
}
