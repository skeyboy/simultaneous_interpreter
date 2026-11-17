import 'dart:async';
import 'dart:io';

import 'manifest.dart';
import 'model.dart';

class UpdateDownload {
  UpdateDownload(this.trust);
  final UpdateTrust trust;
  HttpClient? _client;
  Timer? _retryTimer;
  Completer<void>? _retryWait;
  bool cancelled = false;
  void abort() {
    cancelled = true;
    _client?.close(force: true);
    _retryTimer?.cancel();
    if (_retryWait?.isCompleted == false) _retryWait!.complete();
  }

  Future<void> waitForRetry(Duration duration) {
    if (cancelled) return Future.value();
    final wait = _retryWait = Completer<void>();
    _retryTimer = Timer(duration, () {
      if (!wait.isCompleted) wait.complete();
    });
    return wait.future;
  }

  Future<String?> run({
    required Uri url,
    required File file,
    required int size,
    required String? etag,
    required FutureOr<void> Function(int, String?) onProgress,
    bool rangeRestarted = false,
  }) async {
    final client = _client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15);
    try {
      var offset = await file.exists() ? await file.length() : 0;
      if (offset == size) return etag;
      if (offset > size || etag == null || etag.startsWith('W/')) offset = 0;
      var address = trust.validateUrl(url.toString());
      HttpClientResponse? response;
      for (var redirect = 0; redirect <= 5; redirect++) {
        if (cancelled)
          throw const UpdateFault('DOWNLOAD_PAUSED', 'Download paused');
        final request = await client.getUrl(address);
        request.followRedirects = false;
        request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        if (offset > 0) {
          request.headers.set(HttpHeaders.rangeHeader, 'bytes=$offset-');
          request.headers.set(HttpHeaders.ifRangeHeader, etag!);
        }
        final current = await request.close().timeout(
          const Duration(seconds: 30),
        );
        if ([301, 302, 303, 307, 308].contains(current.statusCode)) {
          final location = current.headers.value(HttpHeaders.locationHeader);
          if (location == null || redirect == 5)
            throw const UpdateFault(
              'UNTRUSTED_SOURCE',
              'Invalid download redirect',
            );
          address = trust.validateUrl(address.resolve(location).toString());
          // Closing the connection avoids draining a potentially unbounded redirect body.
          current.detachSocket().then((socket) => socket.destroy());
          continue;
        }
        response = current;
        break;
      }
      if (response == null)
        throw const UpdateFault(
          'NETWORK_ERROR',
          'Download response unavailable',
          retryable: true,
        );
      if ([401, 403].contains(response.statusCode)) {
        throw const UpdateFault(
          'DOWNLOAD_URL_EXPIRED',
          'Refresh the download authorization',
          retryable: true,
        );
      }
      if (response.statusCode >= 500 || response.statusCode == 429) {
        final header = response.headers.value(HttpHeaders.retryAfterHeader);
        Duration? delay;
        if (header != null) {
          final seconds = int.tryParse(header);
          if (seconds != null) {
            delay = Duration(seconds: seconds.clamp(0, 60));
          } else {
            try {
              delay = HttpDate.parse(header).difference(DateTime.now().toUtc());
            } catch (_) {}
          }
          if (delay != null)
            delay = Duration(
              milliseconds: delay.inMilliseconds.clamp(0, 60000),
            );
        }
        throw UpdateFault(
          'NETWORK_ERROR',
          'Release server temporarily unavailable',
          retryable: true,
          retryAfter: delay,
        );
      }
      if (response.statusCode == 416 && offset > 0 && !rangeRestarted) {
        client.close(force: true);
        await file.writeAsBytes(const [], flush: true);
        return await run(
          url: url,
          file: file,
          size: size,
          etag: null,
          onProgress: onProgress,
          rangeRestarted: true,
        );
      }
      if (![200, 206].contains(response.statusCode)) {
        throw const UpdateFault(
          'INVALID_DOWNLOAD_RESPONSE',
          'Release server rejected the download',
        );
      }
      final encoding = response.headers.value(
        HttpHeaders.contentEncodingHeader,
      );
      if (encoding != null && encoding != 'identity')
        throw const UpdateFault(
          'INVALID_DOWNLOAD_RESPONSE',
          'Encoded downloads are not supported',
        );
      if (response.statusCode == 200) offset = 0;
      final newEtag = response.headers.value(HttpHeaders.etagHeader);
      if (response.statusCode == 206) {
        final range = RegExp(r'^bytes (\d+)-(\d+)/(\d+)$').firstMatch(
          response.headers.value(HttpHeaders.contentRangeHeader) ?? '',
        );
        if (range == null ||
            int.parse(range[1]!) != offset ||
            int.parse(range[3]!) != size ||
            int.parse(range[2]!) != size - 1 ||
            (offset > 0 && newEtag != etag)) {
          throw const UpdateFault(
            'INVALID_DOWNLOAD_RESPONSE',
            'Invalid download range or object identity',
          );
        }
      }
      if (response.contentLength >= 0 &&
          response.contentLength != size - offset) {
        throw const UpdateFault(
          'INVALID_DOWNLOAD_RESPONSE',
          'Unexpected download size',
        );
      }
      await file.parent.create(recursive: true);
      final output = await file.open(
        mode: offset == 0 ? FileMode.write : FileMode.append,
      );
      try {
        await onProgress(offset, newEtag);
        await for (final bytes in response.timeout(
          const Duration(seconds: 30),
        )) {
          if (cancelled)
            throw const UpdateFault('DOWNLOAD_PAUSED', 'Download paused');
          if (offset + bytes.length > size)
            throw const UpdateFault(
              'PACKAGE_HASH_MISMATCH',
              'Download exceeds release size',
            );
          await output.writeFrom(bytes);
          offset += bytes.length;
          await onProgress(offset, newEtag);
        }
        await output.flush();
      } finally {
        await output.close();
      }
      if (offset != size)
        throw const UpdateFault(
          'NETWORK_ERROR',
          'Download interrupted',
          retryable: true,
        );
      return newEtag;
    } finally {
      client.close(force: true);
      _client = null;
    }
  }
}
