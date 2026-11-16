import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_webview/src/web_navigation_history.dart';

void main() {
  final origin = Uri.parse('http://localhost:8081/interpreter');
  bool enabled(List<String?> urls, int? index, {bool native = true}) =>
      canReturnToPreviousPage(
        nativeCanGoBack: native,
        entries: urls
            .map((url) => url == null ? null : Uri.parse(url))
            .toList(),
        currentIndex: index,
        allowedOrigin: origin,
      );
  test('first page and forward-only history cannot go back', () {
    expect(enabled([origin.toString()], 0), false);
    expect(
      enabled([origin.toString(), 'http://localhost:8081/home'], 0),
      false,
    );
    expect(enabled([], null), false);
    expect(enabled([origin.toString()], 4), false);
  });
  test(
    'initial blank page and blocked origins are not available back targets',
    () {
      for (final url in [
        'about:blank',
        'https://example.com/',
        'http://localhost:8082/home',
        'file:///index.html',
        null,
      ]) {
        expect(enabled([url, origin.toString()], 1), false, reason: '$url');
      }
    },
  );
  test(
    'same-origin routes, fragments and same-URL state entries use real history',
    () {
      for (final url in [
        'http://localhost:8081/home',
        'http://localhost:8081/interpreter#room',
        origin.toString(),
      ]) {
        expect(enabled([url, origin.toString()], 1), true);
        expect(enabled([url, origin.toString()], 1, native: false), false);
      }
    },
  );
}
