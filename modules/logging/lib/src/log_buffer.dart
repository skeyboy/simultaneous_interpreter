/// Bounded viewer history and search index, independent of widgets and polling.
class LogBuffer {
  LogBuffer({this.capacity = 1000}) {
    if (capacity < 1) throw ArgumentError.value(capacity, 'capacity');
  }
  final int capacity;
  final _entries = <({Map<String, Object?> row, String text})>[];
  int _cursor = 0;
  int _cutoff = 0;
  int get cursor => _cursor;

  void append(Iterable<Map<String, Object?>> entries) {
    for (final entry in entries) {
      final sequence = entry['sequence'] as int;
      if (sequence <= _cursor) continue;
      final row = Map<String, Object?>.unmodifiable(entry);
      _entries.add((row: row, text: row.values.join(' ').toLowerCase()));
      _cursor = sequence;
    }
    if (_entries.length > capacity) {
      _entries.removeRange(0, _entries.length - capacity);
    }
  }

  void clear() {
    _cutoff = _cursor;
    _entries.clear();
  }

  List<Map<String, Object?>> visible({
    String search = '',
    String level = 'all',
  }) {
    final query = search.toLowerCase();
    return [
      for (final entry in _entries.reversed)
        if ((entry.row['sequence'] as int) > _cutoff &&
            (level == 'all' || entry.row['level'] == level) &&
            entry.text.contains(query))
          entry.row,
    ];
  }
}
