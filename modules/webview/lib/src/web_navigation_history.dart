/// A native back operation must lead to a page the host permits loading.
/// Do not use JS history.length: it includes forward entries and blank pages.
bool canReturnToPreviousPage({
  required bool nativeCanGoBack,
  required List<Uri?> entries,
  required int? currentIndex,
  required Uri? allowedOrigin,
}) {
  if (!nativeCanGoBack ||
      currentIndex == null ||
      currentIndex <= 0 ||
      currentIndex >= entries.length)
    return false;
  final previous = entries[currentIndex - 1];
  if (previous == null) return false;
  if (allowedOrigin == null) return previous.scheme == 'file';
  return previous.scheme == allowedOrigin.scheme &&
      previous.host == allowedOrigin.host &&
      previous.port == allowedOrigin.port;
}
