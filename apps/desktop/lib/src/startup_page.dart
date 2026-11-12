import 'dart:convert';
import 'dart:io';

import 'web_page_url.dart';

/// Optional package configuration, resolved beside the exe rather than the cwd.
Future<String?> readStartupUrl({Directory? executableDirectory}) async {
  final directory =
      executableDirectory ?? File(Platform.resolvedExecutable).parent;
  final config = File('${directory.path}/startup.json');
  if (!await config.exists()) return null;
  final value = jsonDecode(await config.readAsString());
  if (value is! Map<String, dynamic>) {
    throw const FormatException('startup.json must contain a JSON object');
  }
  final url = value['url'];
  if (url == null) return null;
  if (url is! String) {
    throw const FormatException('startup.json url must be a string');
  }
  if (url.trim().isEmpty) return null;
  return parseWebPageUrl(url).toString();
}
