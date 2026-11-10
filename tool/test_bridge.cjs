const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const listeners = new Map();
const calls = [];
const window = {
  addEventListener(name, fn) { if (!listeners.has(name)) listeners.set(name, new Set()); listeners.get(name).add(fn); },
  removeEventListener(name, fn) { listeners.get(name)?.delete(fn); },
  flutter_inappwebview: {async callHandler(name, message) {
    calls.push({name, message});
    if (message.key === 'missing') return {ok:false,error:{code:'METHOD_NOT_FOUND',message:'Unknown method'}};
    return {ok:true,result:message.data};
  }}
};
vm.runInNewContext(fs.readFileSync('apps/desktop/assets/web/bridge.js','utf8'), {window,setTimeout,clearTimeout});
(async () => {
  const payload = {text:"中文 ' \\ \n", nested:[null,true,{n:1}]};
  assert.deepEqual(JSON.parse(JSON.stringify(await window.interpreter.call('echo', payload))), payload);
  assert.equal(await window.interpreter.call('echo', null), null);
  await window.interpreter.createClient('logBridge').call('echo', payload);
  assert.equal(calls[2].name, 'logBridge');
  assert.deepEqual(Object.keys(calls[0].message), ['key','data']);
  await assert.rejects(window.interpreter.call('missing'), /METHOD_NOT_FOUND/);
  const received = [];
  const unsubscribe = window.interpreter.onMessage(detail => received.push(detail));
  for (const fn of listeners.get('receiveFlutter')) fn({detail:{key:'native.message',data:payload}});
  assert.deepEqual(received, [{key:'native.message',data:payload}]);
  unsubscribe();
  assert.equal(listeners.get('receiveFlutter').size, 0);
  assert.equal(window.interpreter.register, undefined);
  assert.equal(window.interpreterBridge, undefined);
  console.log('JS bridge tests passed');
})().catch(error => { console.error(error); process.exitCode = 1; });
