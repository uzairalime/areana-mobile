import '../consts/api_endpoints.dart';

/// Turns a stored `/uploads/...` path into an absolute URL. Full URLs pass through.
String resolveMediaUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty ||
      trimmed.startsWith('http://') ||
      trimmed.startsWith('https://')) {
    return trimmed;
  }
  final base = ApiEndpoints.baseUrl.replaceAll(RegExp(r'/+$'), '');
  final origin = base.endsWith('/api')
      ? base.substring(0, base.length - 4)
      : base;
  return '$origin${trimmed.startsWith('/') ? trimmed : '/$trimmed'}';
}
