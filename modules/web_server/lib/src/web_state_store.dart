import 'dart:convert';

/// The host supplies encrypted persistence. Web repository sources stay intact.
class WebStateStore {
  WebStateStore(Map<String, String> initial, this.persist)
    : _values = Map.of(initial);
  static const maximumBytes = 1024 * 1024;
  final Future<void> Function(String json) persist;
  Map<String, String> _values;
  Future<void> _tail = Future.value();
  Future<void> apply(Object? operation) {
    final next = _tail.then((_) async {
      if (operation is! Map || operation['op'] is! String)
        throw const FormatException('Invalid operation');
      final values = Map<String, String>.of(_values);
      switch (operation['op']) {
        case 'set':
          if (operation['key'] is! String || operation['value'] is! String)
            throw const FormatException('Invalid value');
          values[operation['key'] as String] = operation['value'] as String;
        case 'remove':
          if (operation['key'] is! String)
            throw const FormatException('Invalid key');
          values.remove(operation['key']);
        case 'clear':
          values.clear();
        default:
          throw const FormatException('Invalid operation');
      }
      final json = jsonEncode(values);
      if (utf8.encode(json).length > maximumBytes)
        throw const FormatException('Storage limit exceeded');
      await persist(json);
      _values = values;
    });
    _tail = next.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return next;
  }

  String bootstrapScript(String token) {
    String safe(Object value) => jsonEncode(value)
        .replaceAll('<', r'\u003c')
        .replaceAll('\u2028', r'\u2028')
        .replaceAll('\u2029', r'\u2029');
    return '''<script>(function(){
      const snapshot=${safe(_values)}, token=${safe(token)};
      if(window.location){const url=new URL(window.location.href);url.searchParams.delete('__interpreter_session');window.history.replaceState(window.history.state,'',url.pathname+url.search+url.hash);}
      const storage=window.localStorage, p=Storage.prototype;
      const set=p.setItem, remove=p.removeItem, clear=p.clear;
      if(storage.getItem('__interpreterHostSession')!==token){
        clear.call(storage);
        for(const [key,value] of Object.entries(snapshot)) set.call(storage,key,value);
        set.call(storage,'__interpreterHostSession',token);
      }
      function save(op){
        const xhr=new XMLHttpRequest(); xhr.open('POST','/__interpreter/state',false);
        xhr.setRequestHeader('Content-Type','application/json');
        xhr.setRequestHeader('X-Interpreter-Token',token); xhr.send(JSON.stringify(op));
        if(xhr.status!==200) throw new Error('Host storage persistence failed');
      }
      p.setItem=function(key,value){key=String(key);value=String(value);if(this===storage)save({op:'set',key,value});return set.call(this,key,value);};
      p.removeItem=function(key){key=String(key);if(this===storage)save({op:'remove',key});return remove.call(this,key);};
      p.clear=function(){if(this===storage)save({op:'clear'});return clear.call(this);};
    })();</script>''';
  }
}
