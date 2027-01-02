import '../config/app_config.dart';

/// Origin used when a notification stores a path-only link (`/messages/…`).
/// Mirrors ReelStay's [kNotificationDeepLinkOrigin] pattern.
const kNotificationDeepLinkOrigin = 'https://api.arenax.buzz';

/// Public site. Staging / Sportivo Dev shares `stagging.sportivo.pk`;
/// production shares `sportivo.pk`.
String get kPublicWebOrigin => AppConfig.publicWebOrigin;

const kDeepLinkCustomScheme = 'pitchside';

const kDeepLinkSupportedHosts = {
  'api.arenax.buzz',
  'sportivo.pk',
  'www.sportivo.pk',
  'stagging.sportivo.pk',
};

/// Path prefixes the app accepts for chat + notification deep links.
const kDeepLinkSupportedPaths = [
  '/messages',
  '/chat',
  '/notifications',
  '/bookings',
  '/home',
  '/venues',
  '/join',
];

/// Public venue link. The app claims this path; a browser without the
/// app opens the same URL on the web.
String venueShareUrl(String venueId) =>
    '$kPublicWebOrigin/venues/${Uri.encodeComponent(venueId.trim())}';

/// Public group-join link. Friends open `/join/<shareCode>` on the web.
String bookingJoinUrl({required String shareCode, String joinUrl = ''}) {
  final path = joinUrl.trim();
  if (path.startsWith('http://') || path.startsWith('https://')) return path;
  if (path.startsWith('/')) return '$kPublicWebOrigin$path';
  final code = shareCode.trim();
  return '$kPublicWebOrigin/join/${Uri.encodeComponent(code)}';
}

String bookingJoinShareText({
  required String shareCode,
  String joinUrl = '',
  String venueName = '',
}) {
  final url = bookingJoinUrl(shareCode: shareCode, joinUrl: joinUrl);
  final name = venueName.trim();
  if (name.isEmpty) return 'Join my game:\n$url';
  return 'Join my game at $name:\n$url';
}

String venueShareText({
  required String name,
  required String location,
  required String venueId,
}) {
  final lines = <String>['Check out this amazing venue:', name.trim()];
  final place = location.trim();
  if (place.isNotEmpty) lines.add(place);
  lines.add(venueShareUrl(venueId));
  return lines.join('\n');
}

/// In-app / notification path for Bookings → Past tab.
const kBookingsPastDeepLink = '/bookings?tab=past';

/// Turns a stored notification `link` into a URI the resolver accepts.
Uri? resolveNotificationDeepLink(String? rawLink) {
  final raw = rawLink?.trim();
  if (raw == null || raw.isEmpty) return null;

  final parsed = Uri.tryParse(raw);
  if (parsed == null) return null;
  if (parsed.hasScheme) return parsed;

  return Uri.parse(kNotificationDeepLinkOrigin)
      .resolve(raw.startsWith('/') ? raw : '/$raw');
}

/// `pitchside://messages/id` stores `messages` in the host, not the path.
List<String> deepLinkSegments(Uri uri) {
  final path = [
    for (final segment in uri.pathSegments)
      if (segment.isNotEmpty) segment,
  ];
  final host = uri.host;
  if (uri.scheme == kDeepLinkCustomScheme &&
      host.isNotEmpty &&
      !host.contains('.')) {
    return [host, ...path];
  }
  return path;
}

String deepLinkPath(Uri uri) {
  final segments = deepLinkSegments(uri);
  if (segments.isEmpty) return '/';
  return '/${segments.join('/')}';
}

bool isSupportedDeepLink(Uri uri) {
  if (uri.scheme == kDeepLinkCustomScheme) return true;
  if (uri.scheme == 'https' || uri.scheme == 'http') {
    return kDeepLinkSupportedHosts.contains(uri.host.toLowerCase());
  }
  return false;
}

bool isSupportedDeepLinkPath(String path) {
  if (path == '/' || path.isEmpty) return false;
  for (final prefix in kDeepLinkSupportedPaths) {
    if (path == prefix || path.startsWith('$prefix/')) return true;
  }
  return false;
}
