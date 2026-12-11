/// Converts current, relative, and legacy stored avatar values into a stable
/// public avatar endpoint URL. External image URLs are preserved.
String? resolveAvatarUrl(String? value, String apiBaseUrl) {
  final raw = value?.trim();
  if (raw == null || raw.isEmpty) return null;

  final base = Uri.tryParse(apiBaseUrl.trim());
  if (base == null ||
      !base.hasAuthority ||
      !const {'http', 'https'}.contains(base.scheme.toLowerCase())) {
    return null;
  }

  final parsed = Uri.tryParse(raw);
  if (parsed == null) return null;
  if (parsed.hasScheme || parsed.hasAuthority) {
    if (!const {'http', 'https'}.contains(parsed.scheme.toLowerCase())) {
      return null;
    }
    if (parsed.host.toLowerCase() != base.host.toLowerCase()) {
      return parsed.toString();
    }
  }

  final tokenPattern = RegExp(r'^[A-Za-z0-9_-]{20,120}$');
  final imageExtension = RegExp(
    r'\.(?:jpe?g|png|webp|gif|bmp)$',
    caseSensitive: false,
  );
  String? token;
  for (final segment in parsed.pathSegments.reversed) {
    final candidate = segment.replaceFirst(imageExtension, '');
    if (tokenPattern.hasMatch(candidate)) {
      token = candidate;
      break;
    }
  }

  // Recover old malformed values where the filename was appended to a query.
  if (token == null) {
    final query = raw.contains('?') ? raw.substring(raw.indexOf('?') + 1) : '';
    final match = RegExp(r'[A-Za-z0-9_-]{20,120}').firstMatch(query);
    if (match != null && tokenPattern.hasMatch(match.group(0)!)) {
      token = match.group(0);
    }
  }

  if (token == null) return null;
  return base
      .replace(
        path: '/avatar/$token',
        queryParameters: const {'v': '5'},
        fragment: '',
      )
      .toString();
}
