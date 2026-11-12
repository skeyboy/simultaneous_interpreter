/// Parse an explicit web address without guessing a scheme or changing its path.
Uri parseWebPageUrl(String value) {
  final address = value.trim();
  final uri = Uri.tryParse(address);
  if (uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty ||
      RegExp(r'\s').hasMatch(address) ||
      uri.userInfo.isNotEmpty ||
      (uri.hasPort && (uri.port < 1 || uri.port > 65535))) {
    throw const FormatException(
      'Enter a valid HTTP/HTTPS web URL, e.g. http://localhost:5173',
    );
  }
  return uri;
}
