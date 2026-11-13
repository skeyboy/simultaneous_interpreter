const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync('apps/desktop/assets/web/web_shortcut_demo.js', 'utf8');
function fixture(debug) {
  const elements = new Map(), listeners = new Map(), calls = [], stored = new Map();
  let receive;
  const element = id => {
    if (!elements.has(id)) elements.set(id, {hidden: true, textContent: '', value: ''});
    return elements.get(id);
  };
  const window = {__INTERPRETER_DEBUG__: debug,
    addEventListener: (name, fn) => listeners.set(name, fn),
    flutter_inappwebview: {async callHandler(name, payload) {
      calls.push({name, payload: JSON.parse(JSON.stringify(payload))});
      return {success: true};
    }},
  };
  vm.runInNewContext(source, {
    window, document: {querySelector: element, hasFocus: () => false, visibilityState: 'hidden'},
    localStorage: {getItem: key => stored.get(key) ?? null, setItem: (key, value) => stored.set(key, value)},
    interpreter: {ready: async () => {}, onMessage: fn => { receive = fn; return () => { receive = null; }; }},
    setTimeout, console,
  });
  return {window, elements, element, listeners, calls, stored,
    receive: action => receive?.({key: 'interpreterShortcut', data: {action}})};
}
const tick = () => new Promise(resolve => setImmediate(resolve));
(async () => {
  const release = fixture(false);
  assert.equal(release.calls.length, 0);
  assert.equal(release.elements.size, 0);
  const demo = fixture(true);
  await demo.window.webShortcutDemo.ready;
  assert.equal(demo.calls[0].name, 'interpreterSetShortcuts');
  assert.equal(demo.calls[0].payload.enabled, false);
  const config = {enabled: true, bindings: [{action: 'new.dynamic.action', modifiers: ['Alt'], keys: ['M']}]};
  demo.element('#web-shortcut-config').value = JSON.stringify(config);
  demo.element('#web-shortcut-apply').onclick();
  await tick();
  assert.deepEqual(demo.calls.at(-1).payload, config);
  assert.ok(demo.stored.has('web-shortcut-demo:v1'));
  demo.receive('microphone');
  assert.equal(demo.window.webShortcutDemo.received.length, 0);
  demo.receive('new.dynamic.action');
  assert.equal(demo.window.webShortcutDemo.received.length, 1);
  assert.equal(demo.window.webShortcutDemo.received[0].focused, false);
  demo.listeners.get('focusin')({target: {closest: () => ({})}});
  demo.receive('new.dynamic.action'); // paused immediately before native reply
  assert.equal(demo.window.webShortcutDemo.received.length, 1);
  await tick();
  assert.equal(demo.calls.at(-1).payload.enabled, false);
  demo.listeners.get('focusout')({relatedTarget: null});
  await tick();
  assert.equal(demo.calls.at(-1).payload.enabled, true);
  demo.receive('new.dynamic.action');
  assert.equal(demo.window.webShortcutDemo.received.length, 2);
  demo.listeners.get('pagehide')();
  await tick();
  assert.equal(demo.calls.at(-1).payload.enabled, false);
  demo.receive('new.dynamic.action');
  assert.equal(demo.window.webShortcutDemo.received.length, 2);
  console.log('Web-driven demo: startup, full configuration edits, dynamic action, background delivery, input pause, resume and teardown passed');
})().catch(error => { console.error(error); process.exitCode = 1; });
