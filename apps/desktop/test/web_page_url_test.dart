import 'package:flutter_test/flutter_test.dart';
import 'package:simultaneous_interpreter/src/web_page_url.dart';

void main() {
  test('accepts HTTP/HTTPS, localhost, IPs, ports and full page URLs', () {
    for (final value in [
      'https://example.com/path?q=1#section',
      'http://localhost:5173',
      'http://127.0.0.1:8080/index.html',
      'http://[::1]:5173/',
      'HTTPS://example.com/',
    ]) {
      expect(parseWebPageUrl('  $value  '), Uri.parse(value));
    }
  });

  test('rejects missing hosts, unsupported schemes and invalid ports', () {
    for (final value in [
      '',
      'example.com',
      'https://',
      'https:///path',
      'file:///C:/index.html',
      'javascript:alert(1)',
      'ftp://example.com',
      'http://bad host/',
      'http://localhost:0',
      'http://localhost:65536',
      'http://localhost:abc',
      'https://user:password@example.com',
    ]) {
      expect(
        () => parseWebPageUrl(value),
        throwsFormatException,
        reason: value,
      );
    }
  });
}
