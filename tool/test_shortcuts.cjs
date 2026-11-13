const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
(async () => {
  const calls = []; let listener, executions = 0, release;
  const client = {ready: async () => {}, async call(key, data) {
    calls.push({key, data});
    if (key === 'shortcut.ready') return {documentGeneration: 12};
    if (key === 'shortcut.list') return {revision: 7, bindings: []};
    return {accepted: true};
  }};
  const window = {};
  vm.runInNewContext(fs.readFileSync('apps/desktop/assets/web/shortcuts.js', 'utf8'), {
    window, crypto: {randomUUID: () => 'operation'}, setTimeout,
    interpreter: {createClient: () => client, onMessage(fn) {listener = fn; return () => {listener = null;};}},
  });
  const keyboard = await window.InterpreterShortcuts.attach({client, actions: {
    'web.toggleSubtitle': async () => {executions++; await new Promise(resolve => {release = resolve;}); return {visible: true};},
  }});
  assert.deepEqual(calls.map(call => call.key), ['shortcut.ready', 'shortcut.activate', 'shortcut.list']);
  const event = id => ({key: 'shortcut.fired', data: {invocationId: id, documentGeneration: 12,
    actionId: 'web.toggleSubtitle', expiresAt: new Date(Date.now() + 2000).toISOString()}});
  const pending = listener(event('first'));
  await listener(event('duplicate-action'));
  assert.equal(executions, 1);
  assert.equal(calls.at(-1).data.status, 'skipped');
  release(); await pending;
  assert.equal(calls.at(-1).data.status, 'succeeded');
  await listener(event('first')); assert.equal(executions, 1);
  const stale = event('stale'); stale.data.documentGeneration = 11;
  await listener(stale); assert.equal(executions, 1);
  const expired = event('expired'); expired.data.expiresAt = '2000-01-01';
  await listener(expired); assert.equal(calls.at(-1).data.status, 'skipped');
  await keyboard.save({id: 'subtitle.toggle'});
  assert.equal(calls.at(-1).key, 'shortcut.bind'); assert.equal(calls.at(-1).data.expectedRevision, 7);
  await keyboard.dispose(); assert.equal(listener, null);
  assert.equal(calls.at(-1).key, 'shortcut.ready'); assert.equal(calls.at(-1).data.actionIds.length, 0);
  console.log('Shortcut SDK: handshake, action mutex, completion, stale/duplicate/expired events, save revision and teardown passed');
})().catch(error => {console.error(error); process.exitCode = 1;});
