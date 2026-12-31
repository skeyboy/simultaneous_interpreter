import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';

import 'model.dart';

class UpdateTrust {
  UpdateTrust({
    required Map<String, List<int>> publicKeys,
    required Set<String> downloadHosts,
    this.allowLoopbackHttpForTests = false,
    this.allowUnsignedReleases = false,
  }) : publicKeys = Map.unmodifiable(
         publicKeys.map(
           (key, value) => MapEntry(key, List<int>.unmodifiable(value)),
         ),
       ),
       downloadHosts = Set.unmodifiable(
         downloadHosts.map((host) => host.toLowerCase()),
       );
  final Map<String, List<int>> publicKeys;
  final Set<String> downloadHosts;
  final bool allowLoopbackHttpForTests;
  final bool allowUnsignedReleases;
  bool get enabled =>
      (allowUnsignedReleases || publicKeys.isNotEmpty) &&
      downloadHosts.isNotEmpty;
  Uri validateUrl(String input) {
    final uri = Uri.tryParse(input);
    final testHttp =
        allowLoopbackHttpForTests &&
        uri?.scheme == 'http' &&
        ['localhost', '127.0.0.1', '::1'].contains(uri?.host);
    if (uri == null ||
        (!testHttp && uri.scheme != 'https') ||
        !downloadHosts.contains(uri.host.toLowerCase()) ||
        uri.userInfo.isNotEmpty ||
        uri.fragment.isNotEmpty ||
        (!testHttp && uri.port != 443)) {
      throw const UpdateFault(
        'UNTRUSTED_SOURCE',
        'Download URL is not an approved release source',
      );
    }
    return uri;
  }
}

class UpdateManifest {
  UpdateManifest._(this.data, this.signed);
  final UpdateJson data;
  final UpdateJson signed;
  UpdateJson get envelope => signed;
  String get releaseId => data['releaseId'] as String;
  String get version => data['version'] as String;
  String get sha256 => data['sha256'] as String;
  int get size => data['sizeBytes'] as int;
  int get sequence => data['releaseSequence'] as int;
  bool get unsigned => signed['unsigned'] == true;

  UpdateManifest withHash(String hash) {
    final next = {...data, 'sha256': hash};
    return UpdateManifest._(
      Map.unmodifiable(next),
      Map.unmodifiable({
        ...signed,
        'payloadBase64': base64Encode(utf8.encode(jsonEncode(next))),
      }),
    );
  }

  static Future<UpdateManifest> fromUrl(
    Uri url,
    String version,
    UpdateTrust trust,
    UpdateJson host,
    int sequence, {
    String? expectedSha256,
  }) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    var address = url;
    int size = 0;
    String? etag;
    try {
      for (var attempt = 0; attempt < 3; attempt++) {
        final request = await client.headUrl(
          trust.validateUrl(address.toString()),
        );
        request.followRedirects = false;
        request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        final response = await request.close().timeout(
          const Duration(seconds: 5),
        );
        final location = response.headers.value(HttpHeaders.locationHeader);
        if ([301, 302, 303, 307, 308].contains(response.statusCode) &&
            location != null) {
          address = trust.validateUrl(address.resolve(location).toString());
          continue;
        }
        if (response.statusCode != 200) {
          throw UpdateFault(
            'DOWNLOAD_HTTP_ERROR',
            'Installer URL returned HTTP ${response.statusCode}',
          );
        }
        size = response.contentLength;
        etag = response.headers.value(HttpHeaders.etagHeader);
        break;
      }
    } finally {
      client.close(force: true);
    }
    if (size <= 0)
      throw const UpdateFault(
        'DOWNLOAD_SIZE_UNAVAILABLE',
        'Installer server did not provide its file size',
      );
    final data = <String, Object?>{
      'schemaVersion': 1,
      'releaseId': 'url-$version-$sequence',
      'appId': host['appId'],
      'channel': host['updateChannel'],
      'appMode': host['appMode'],
      'platform': host['platform'],
      'arch': host['processArch'],
      'packageLayout': host['packageLayout'],
      'packageType': 'inno-exe',
      'version': version,
      'buildNumber': sequence,
      'releaseSequence': sequence,
      'minOsBuildX64': 0,
      'minOsBuildArm64': 0,
      'minBridgeProtocolVersion': 1,
      'sizeBytes': size,
      'sha256': expectedSha256 ?? '0' * 64,
      'expiresAt': DateTime.now()
          .toUtc()
          .add(const Duration(days: 30))
          .toIso8601String(),
    };
    return verify(
      {
        'unsigned': true,
        if (etag != null && !etag.startsWith('W/')) 'sourceEtag': etag,
        if (expectedSha256 != null) 'pinned': true,
        'payloadBase64': base64Encode(utf8.encode(jsonEncode(data))),
      },
      trust,
      host,
    );
  }

  static Future<UpdateManifest> verify(
    Object? input,
    UpdateTrust trust,
    UpdateJson host, {
    DateTime? now,
    bool allowExpired = false,
  }) async {
    if (input == null) {
      throw const UpdateFault(
        'RELEASE_METADATA_REQUIRED',
        'A signed release manifest is required',
      );
    }
    final envelope = updateObject(input);
    try {
      final bytes = base64Decode(
        updateString(envelope, 'payloadBase64', max: 65536),
      );
      if (!(trust.allowUnsignedReleases && envelope['unsigned'] == true)) {
        final key = trust.publicKeys[updateString(envelope, 'keyId', max: 128)];
        if (key == null || key.length != 32)
          throw const FormatException('Unknown release key');
        final signature = base64Decode(
          updateString(envelope, 'signatureBase64', max: 128),
        );
        if (signature.length != 64 ||
            !await Ed25519().verify(
              bytes,
              signature: Signature(
                signature,
                publicKey: SimplePublicKey(key, type: KeyPairType.ed25519),
              ),
            )) {
          throw const FormatException('Invalid signature');
        }
      }
      final source = utf8.decode(bytes);
      _rejectDuplicateKeys(source);
      final data = updateObject(jsonDecode(source));
      const fields = {
        'schemaVersion',
        'releaseId',
        'appId',
        'channel',
        'appMode',
        'platform',
        'arch',
        'packageLayout',
        'packageType',
        'version',
        'buildNumber',
        'releaseSequence',
        'minOsBuildX64',
        'minOsBuildArm64',
        'minBridgeProtocolVersion',
        'sizeBytes',
        'sha256',
        'expiresAt',
      };
      if (data.keys.any((key) => !fields.contains(key)) ||
          data['schemaVersion'] != 1) {
        throw const FormatException('Unsupported release schema');
      }
      for (final field in [
        'releaseId',
        'appId',
        'channel',
        'appMode',
        'platform',
        'arch',
        'packageLayout',
        'packageType',
        'version',
        'sha256',
        'expiresAt',
      ]) {
        updateString(data, field, max: 256);
      }
      for (final field in [
        'buildNumber',
        'releaseSequence',
        'minOsBuildX64',
        'minOsBuildArm64',
        'minBridgeProtocolVersion',
        'sizeBytes',
      ]) {
        if (data[field] is! int || (data[field] as int) < 0)
          throw FormatException('Invalid $field');
      }
      if (!RegExp(r'^\d+(\.\d+){2}$').hasMatch(data['version'] as String) ||
          !RegExp(r'^[0-9a-f]{64}$').hasMatch(data['sha256'] as String) ||
          (data['sizeBytes'] as int) <= 0 ||
          (data['sizeBytes'] as int) > 8 * 1024 * 1024 * 1024) {
        throw const FormatException('Invalid release identity');
      }
      final expires = DateTime.parse(data['expiresAt'] as String);
      if (!(data['expiresAt'] as String).endsWith('Z') ||
          (!allowExpired && !expires.isAfter(now ?? DateTime.now().toUtc()))) {
        throw const UpdateFault(
          'MANIFEST_EXPIRED',
          'Release authorization has expired',
        );
      }
      if (data['appId'] != host['appId'] ||
          data['platform'] != host['platform'] ||
          data['channel'] != host['updateChannel'] ||
          data['appMode'] != host['appMode'] ||
          data['packageType'] != 'inno-exe' ||
          data['packageLayout'] != host['packageLayout'] ||
          !['x64', 'arm64', 'universal'].contains(data['arch']) ||
          (data['arch'] != 'universal' &&
              data['arch'] != host['processArch']) ||
          (data['arch'] == 'universal' &&
              host['packageLayout'] != 'universal') ||
          (data['minBridgeProtocolVersion'] as int) > 1 ||
          (host['osBuild'] as int? ?? 0) <
              (data[host['osArch'] == 'arm64'
                      ? 'minOsBuildArm64'
                      : 'minOsBuildX64']
                  as int)) {
        throw const UpdateFault(
          'INCOMPATIBLE_PACKAGE',
          'Release does not match this application',
        );
      }
      return UpdateManifest._(
        Map.unmodifiable(data),
        Map.unmodifiable(envelope),
      );
    } on UpdateFault {
      rethrow;
    } catch (_) {
      throw const UpdateFault(
        'INVALID_MANIFEST_SIGNATURE',
        'Release manifest validation failed',
      );
    }
  }
}

// Check object keys before jsonDecode (which otherwise keeps the last duplicate).
void _rejectDuplicateKeys(String source) {
  var offset = 0;
  void whitespace() {
    while (offset < source.length && ' \r\n\t'.contains(source[offset])) {
      offset++;
    }
  }

  String string() {
    final start = offset++;
    while (offset < source.length) {
      if (source[offset] == '\\') {
        offset += 2;
        continue;
      }
      if (source[offset++] == '"')
        return jsonDecode(source.substring(start, offset)) as String;
    }
    throw const FormatException('Unclosed string');
  }

  late void Function(int) value;
  value = (depth) {
    if (depth > 32) throw const FormatException('Excessive JSON nesting');
    whitespace();
    if (offset >= source.length) throw const FormatException('Missing value');
    if (source[offset] == '"') {
      string();
      return;
    }
    if (source[offset] == '{' || source[offset] == '[') {
      final object = source[offset++] == '{';
      final end = object ? '}' : ']';
      final keys = <String>{};
      whitespace();
      if (offset < source.length && source[offset] == end) {
        offset++;
        return;
      }
      while (true) {
        whitespace();
        if (object) {
          if (source[offset] != '"' || !keys.add(string()))
            throw const FormatException('Duplicate key');
          whitespace();
          if (source[offset++] != ':')
            throw const FormatException('Missing colon');
        }
        value(depth + 1);
        whitespace();
        if (source[offset++] == end) break;
        if (source[offset - 1] != ',')
          throw const FormatException('Missing comma');
      }
    } else {
      while (offset < source.length && !',]} \n\r\t'.contains(source[offset])) {
        offset++;
      }
    }
  };
  value(0);
  whitespace();
  if (offset != source.length) throw const FormatException('Trailing JSON');
}
