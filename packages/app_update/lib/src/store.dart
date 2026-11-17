import 'dart:convert';
import 'dart:io';

import 'model.dart';

class UpdateStore {
  UpdateStore(this.directory);
  final Directory directory;
  Future<void> _writes = Future.value();
  File get _file => File('${directory.path}/state.json');

  Future<UpdateJson?> read() async {
    if (!await _file.exists()) return null;
    try {
      if (await _file.length() > 1024 * 1024)
        throw const FormatException('Update state too large');
      final state = updateObject(jsonDecode(await _file.readAsString()));
      if (state['schemaVersion'] != 1 ||
          state['highestSequence'] is! int ||
          (state['highestSequence'] as int) < 0) {
        throw const FormatException('Invalid update state');
      }
      final task = state['task'];
      if (task != null) {
        final data = updateObject(task);
        if (!RegExp(r'^[a-f0-9]{32}$')
                .hasMatch(data['taskId'] as String? ?? '') ||
            data['revision'] is! int ||
            data['state'] is! String ||
            data['downloadedBytes'] is! int ||
            data['releaseId'] is! String ||
            data['sha256'] is! String) {
          throw const FormatException('Invalid persisted task');
        }
      }
      return state;
    } catch (error) {
      if (error is! FormatException &&
          error is! UpdateFault &&
          error is! TypeError)
        rethrow;
      await _file.rename(
        '${_file.path}.${DateTime.now().millisecondsSinceEpoch}.corrupt',
      );
      return null;
    }
  }

  Future<void> write(UpdateJson state) {
    final bytes = jsonEncode(state);
    final write = _writes.then((_) async {
      await directory.create(recursive: true);
      final temporary = File('${_file.path}.tmp');
      await temporary.writeAsString(bytes, flush: true);
      // Dart File.rename replaces an existing file on the same filesystem.
      await temporary.rename(_file.path);
    });
    _writes = write.catchError((Object _) {});
    return write;
  }
}
