/// An intentionally public business failure. Never wrap internal exceptions here.
class BridgeFault implements Exception {
  const BridgeFault(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => '$code: $message';
}
