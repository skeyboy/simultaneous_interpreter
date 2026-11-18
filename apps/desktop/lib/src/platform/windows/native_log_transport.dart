import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

import 'dart:io';
import 'dart:convert';

import 'package:interpreter_logging/logging.dart';

class NativeLogTransport implements LogTransport {
  static const channel = MethodChannel('interpreter/windows');
  @override
  Future<void> append(Map<String, Object?> entry) async {
    await channel.invokeMethod<void>('logs.append', entry);
    const debugLogFile = String.fromEnvironment('DEBUG_LOG_FILE');
    if (kDebugMode && debugLogFile.isNotEmpty) {
      try {
        final file = File(debugLogFile);
        await file.parent.create(recursive: true);
        await file.writeAsString(
          '${jsonEncode(entry)}\n',
          mode: FileMode.append,
          flush: true,
        );
      } catch (_) {
        // A diagnostic file cannot interrupt logging or application operation.
      }
    }
  }

  @override
  Future<List<Map<String, Object?>>> read({int afterSequence = 0}) async =>
      (await channel.invokeListMethod<Object?>('logs.read', afterSequence) ??
              [])
          .map((value) => Map<String, Object?>.from(value as Map))
          .toList();
}
