import 'dart:io';

typedef UpdateJson = Map<String, Object?>;

class UpdateFault implements Exception {
  const UpdateFault(
    this.code,
    this.message, {
    this.retryable = false,
    this.retryAfter,
  });
  final String code;
  final String message;
  final bool retryable;
  final Duration? retryAfter;
  UpdateJson toJson() => {
    'code': code,
    'message': message,
    'retryable': retryable,
  };
  @override
  String toString() => '$code: $message';
}

UpdateJson updateObject(Object? value) {
  if (value is! Map || value.keys.any((key) => key is! String)) {
    throw const UpdateFault('INVALID_REQUEST', 'Expected a JSON object');
  }
  return Map<String, Object?>.from(value);
}

String updateString(UpdateJson data, String key, {int max = 4096}) {
  final value = data[key];
  if (value is! String ||
      value.isEmpty ||
      value.length > max ||
      value.contains('\x00')) {
    throw UpdateFault('INVALID_REQUEST', 'Invalid $key');
  }
  return value;
}

String normalizeUpdateVersion(String value) =>
    value.trim().replaceFirst(RegExp('^[vV]'), '');

/// Implemented by the application host, never by caller-supplied JavaScript.
abstract interface class UpdatePlatform {
  UpdateJson get info;
  bool get canInstall;
  Future<void> verifyInstaller(File file);

  /// Must inspect actual native business state, not a JS-provided busy flag.
  Future<bool> isBusy();
  Future<int?> availableBytes(Directory directory);

  /// Start the visible installer. Return only after successful startup so the
  /// host can exit; the helper then tracks installation independently.
  Future<void> handoff({
    required File file,
    required UpdateJson task,
    required Directory directory,
  });
  Future<void> exitApplication();

  /// Return persisted helper outcome, or null while no result is available.
  Future<UpdateJson?> installationResult(Directory directory);
}
