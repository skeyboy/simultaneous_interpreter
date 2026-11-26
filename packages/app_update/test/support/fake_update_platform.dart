import 'dart:io';

import 'package:interpreter_app_update/interpreter_app_update.dart';

final hostInfo = <String, Object?>{
  'appId': 'simultaneous_interpreter',
  'platform': 'windows',
  'osArch': 'arm64',
  'processArch': 'arm64',
  'version': '1.0.0',
  'buildNumber': 1,
  'releaseSequence': 1,
  'updateChannel': 'stable',
  'appMode': 'release',
  'packageLayout': 'arm64',
  'osBuild': 22621,
};

class FakePlatform implements UpdatePlatform {
  bool busy = true;
  int verifications = 0;
  int handoffs = 0;
  int exits = 0;
  bool invalidInstaller = false;
  int diskBytes = 1024 * 1024 * 1024;
  UpdateJson? outcome;
  UpdateFault? handoffError;
  @override
  bool canInstall = true;
  @override
  UpdateJson info = {...hostInfo};
  @override
  Future<void> verifyInstaller(File file) async {
    verifications++;
    if (invalidInstaller)
      throw const UpdateFault('PACKAGE_SIGNATURE_INVALID', 'Invalid signature');
  }

  @override
  Future<bool> isBusy() async => busy;
  @override
  Future<int?> availableBytes(Directory directory) async => diskBytes;
  @override
  Future<void> handoff({
    required File file,
    required UpdateJson task,
    required Directory directory,
  }) async {
    if (!await file.exists()) throw StateError('Installer payload is missing');
    handoffs++;
    if (handoffError != null) throw handoffError!;
  }

  @override
  Future<void> exitApplication() async {
    exits++;
  }

  @override
  Future<UpdateJson?> installationResult(Directory directory) async => outcome;
}
