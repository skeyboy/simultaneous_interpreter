import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';

/// Run after Authenticode signing. Secrets must live outside this repository.
Future<void> main(List<String> args) async {
  if (args.length != 4) {
    stderr.writeln(
      'Usage: dart run tool/sign_release.dart <setup.exe> <manifest-metadata.json> <private-key.json> <output.json>',
    );
    exitCode = 64;
    return;
  }
  final file = File(args[0]);
  final metadata = Map<String, Object?>.from(
    jsonDecode(await File(args[1]).readAsString()) as Map,
  );
  final secret = Map<String, Object?>.from(
    jsonDecode(await File(args[2]).readAsString()) as Map,
  );
  final seed = base64Decode(secret['seedBase64'] as String);
  if (seed.length != 32)
    throw const FormatException('Ed25519 seed must be 32 bytes');
  final algorithm = Ed25519();
  final key = await algorithm.newKeyPairFromSeed(seed);
  final payload = utf8.encode(
    jsonEncode({
      ...metadata,
      'schemaVersion': 1,
      'sizeBytes': await file.length(),
      'sha256': (await sha256.bind(file.openRead()).first).toString(),
    }),
  );
  final signature = await algorithm.sign(payload, keyPair: key);
  await File(args[3]).writeAsString(
    const JsonEncoder.withIndent('  ').convert({
      'keyId': secret['keyId'],
      'payloadBase64': base64Encode(payload),
      'signatureBase64': base64Encode(signature.bytes),
    }),
    flush: true,
  );
  // Only public information is printed; no seed or private key bytes.
  final public = await key.extractPublicKey();
  stdout.writeln('Public key: ${base64Encode(public.bytes)}');
  stdout.writeln('Manifest: ${File(args[3]).absolute.path}');
}
