import 'package:interpreter_logging/logging.dart';

import 'dart:io';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'platform/windows/native_shortcut_transport.dart';

import 'package:interpreter_webview/interpreter_webview.dart';

import 'web_page_url.dart';
import 'web_runtime_host.dart';
import 'bundled_web_resources.dart';
import 'versioned_web_bundle.dart';
import 'platform/windows/native_app_update.dart';

/// Host-owned initialization for local files or a web URL.
class DesktopRuntime {
  bool _webviewReady = false;
  bool _closed = false;
  Future<void> _initialize({String profile = 'default'}) async {
    if (_closed) throw StateError('Runtime closed');
    if (!_webviewReady) {
      await DesktopWebRuntime.initialize(profile: profile);
      _webviewReady = true;
    }
    if (_closed) throw StateError('Runtime closed');
  }

  Future<void> startUrl(String address) async {
    DesktopWebRuntime.isBundledDemo = false;
    DesktopWebRuntime.isBundledBusiness = false;
    final uri = parseWebPageUrl(address);
    await _initialize();
    DesktopWebRuntime.contentUri = uri;
    await NativeShortcutTransport.instance.activateProfile(
      'origin:${uri.origin}',
    );
    AppLogger.instance.info('Web URL ready', source: 'runtime');
  }

  Future<void> start(String? folder) async {
    AppLogger.instance.info('Starting local web runtime', source: 'runtime');
    const configured = String.fromEnvironment('WEB_ROOT');
    final base =
        '${File(Platform.resolvedExecutable).parent.path}/data/flutter_assets/assets/web';
    final bundled =
        '$base/${WebRuntimeHost.mode == 'debug' ? 'debug' : 'release'}';
    final manifest = File('$bundled/web-build.json');
    final business =
        !const bool.fromEnvironment('USE_BUNDLED_DEMO') &&
        folder == null &&
        configured.isEmpty &&
        await manifest.exists();
    if (!business &&
        !(kDebugMode && const bool.fromEnvironment('USE_BUNDLED_DEMO')) &&
        folder == null &&
        configured.isEmpty &&
        (WebRuntimeHost.mode != 'debug' ||
            const bool.fromEnvironment('PACKAGED_APP'))) {
      throw StateError(
        'Bundled Web resources are missing. Build with tool/package_windows.ps1.',
      );
    }
    var directory =
        folder ??
        (configured.isNotEmpty
            ? configured
            : business
            ? bundled
            : base);
    DesktopWebRuntime.isBundledBusiness = business;
    PreparedWebBundle? prepared;
    if (business) {
      final info = await NativeAppUpdate.channel
          .invokeMapMethod<String, dynamic>('info');
      final support = Platform.environment['LOCALAPPDATA'];
      if (info == null || support == null) {
        throw StateError('Installed application identity unavailable');
      }
      prepared = await VersionedWebBundle.prepare(
        assets: Directory(bundled),
        cacheRoot: Directory('$support/SimultaneousInterpreter/web'),
        mode: WebRuntimeHost.mode == 'debug' ? 'debug' : 'release',
        version: '${info['version']}+${info['buildNumber']}',
        expectedResourceSha256: const String.fromEnvironment(
          'WEB_RESOURCE_SHA256',
        ),
        expectedArchiveSha256: const String.fromEnvironment(
          'WEB_ARCHIVE_SHA256',
        ),
      );
      directory = prepared.directory.path;
    }
    final canonical = await Directory(directory).resolveSymbolicLinks();
    final demo = !business && folder == null && configured.isEmpty;
    var profile = demo ? 'demo' : 'directory-${_directoryId(canonical)}';
    BundledWebResources? resources;
    if (business) {
      resources = prepared!.resources;
      profile = resources.profile;
    }
    final browserProfile = resources == null
        ? profile
        : '${resources.browserProfile}-${_directoryId(Platform.resolvedExecutable).padLeft(8, '0')}';
    await _initialize(profile: browserProfile);
    final address = await WebRuntimeHost.channel.invokeMethod<String>(
      'acquire',
      {'directory': canonical, 'business': business, 'profile': profile},
    );
    if (address == null) throw StateError('Web service did not return a URL');
    final origin = Uri.parse(address);
    if (_closed) {
      throw StateError('Runtime closed');
    }
    DesktopWebRuntime.contentUri = origin.replace(
      path: business
          ? (resources!.hashRouter ? '/' : '/interpreter')
          : '/index.html',
      fragment: resources?.hashRouter == true ? '/interpreter' : '',
    );
    DesktopWebRuntime.isBundledDemo = demo;
    await NativeShortcutTransport.instance.activateProfile(
      DesktopWebRuntime.isBundledDemo
          ? 'builtin'
          : business
          ? 'business:${WebRuntimeHost.mode}:$profile'
          : 'directory:${canonical.toLowerCase()}',
    );
    AppLogger.instance.info(
      'Local web server ready',
      source: 'server',
      data: {
        'url': DesktopWebRuntime.contentUri?.replace(query: '').toString(),
        'directory': canonical,
        if (prepared != null) 'extractedVersion': prepared.version,
        if (resources != null) 'resourceSha256': resources.resourceSha256,
        if (resources != null) 'webCommit': resources.webCommit,
        'browserProfile': browserProfile,
      },
    );
  }

  Future<void> dispose() async {
    _closed = true;
  }

  static String _directoryId(String path) {
    var hash = 2166136261;
    for (final byte in utf8.encode(path.toLowerCase())) {
      hash = ((hash ^ byte) * 16777619) & 0xffffffff;
    }
    return hash.toRadixString(16);
  }
}
