import 'package:flutter_test/flutter_test.dart';
import 'package:interpreter_logging/logging.dart';

Map<String, Object?> entry(int sequence, {String level = 'info'}) => {
  'sequence': sequence,
  'level': level,
  'message': 'Line $sequence 中文',
};

void main() {
  test(
    'history bounds snapshots, ignores repeats and filters newest first',
    () {
      final buffer = LogBuffer(capacity: 2);
      final first = entry(1);
    final second = entry(2);
    buffer.append([first, second, entry(3, level: 'error')]);
    second['message'] = 'mutated';
      buffer.append([entry(3)]);
      expect(buffer.cursor, 3);
      expect(buffer.visible().map((row) => row['sequence']), [3, 2]);
      expect(buffer.visible(search: 'LINE 3 中文', level: 'error').length, 1);
      expect(buffer.visible(search: 'mutated'), isEmpty);
      expect(
        () => buffer.visible().first['message'] = 'edit',
        throwsUnsupportedError,
      );
    },
  );

  test(
    'clear releases visible history while preserving incremental cursor',
    () {
      final buffer = LogBuffer()..append([entry(1), entry(2)]);
      buffer.clear();
      expect(buffer.cursor, 2);
      expect(buffer.visible(), isEmpty);
      buffer.append([entry(1), entry(2), entry(3)]);
      expect(buffer.visible().single['sequence'], 3);
      expect(() => LogBuffer(capacity: 0), throwsArgumentError);
    },
  );
}
