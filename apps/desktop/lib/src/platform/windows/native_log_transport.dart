import 'package:flutter/services.dart';
import 'package:interpreter_logging/logging.dart';

class NativeLogTransport implements LogTransport {
  static const channel = MethodChannel('interpreter/windows');
  @override
  Future<void> append(Map<String, Object?> entry) =>
      channel.invokeMethod<void>('logs.append', entry);
  @override
  Future<List<Map<String, Object?>>> read({int afterSequence = 0}) async =>
      (await channel.invokeListMethod<Object?>('logs.read', afterSequence) ??
              [])
          .map((value) => Map<String, Object?>.from(value as Map))
          .toList();
}
