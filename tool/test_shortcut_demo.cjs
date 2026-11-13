const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync('apps/desktop/assets/web/shortcut_demo.js', 'utf8');

function fixture(debug, capabilities = true) {
  const elements = new Map();
  const listeners = new Map();
  const calls = [];
  const translations = JSON.parse(fs.readFileSync('modules/localization/lib/i18n/en.i18n.json')).web;
  const element = selector => {
    if (!elements.has(selector)) elements.set(selector, {
      hidden: selector === '#shortcut-demo', textContent: '', disabled: false,
      value: selector === '#shortcut-mode' ? 'simulated' : selector === '#shortcut-code' ? 'F9' : '0',
      checked: ['#shortcut-control', '#shortcut-shift'].includes(selector),
      querySelectorAll: () => [...elements.values()], focus() {},
    });
    return elements.get(selector);
  };
  const window = {__INTERPRETER_DEBUG__: debug, crypto: {randomUUID: () => 'test-' + calls.length},
    addEventListener(name, callback) { listeners.set(name, callback); }};
  let message;
  const context = {window, document: {querySelector: element, hasFocus: () => false, visibilityState: 'hidden'},
    webI18n: {t: key => translations[key] ?? key}, setTimeout, clearTimeout, console,
    interpreter: {onMessage(callback) { message = callback; return () => { message = null; }; },
      createClient: () => ({async call(key, data) {
        calls.push({key, data});
        if (!capabilities) throw Object.assign(new Error('unavailable'), {code: 'HANDLER_NOT_FOUND'});
        if (key === 'shortcut.capabilities') return {available: true};
        if (key === 'shortcut.ready') return {documentGeneration: 7};
        if (key === 'shortcut.list') return {revision: 0, bindings: []};
        return {accepted: true};
      }})},
  };
  vm.runInNewContext(source, context);
  return {window, elements, calls, listeners, message: data => message?.(data), element};
}
const tick = () => new Promise(resolve => setImmediate(resolve));
(async () => {
  const release = fixture(false);
  assert.equal(release.window.shortcutDemo, undefined);
  assert.equal(release.calls.length, 0);
  assert.equal(release.elements.size, 0); // No initialization or DOM exposure in Release.

  const demo = fixture(true);
  await tick();
  assert.equal(demo.element('#shortcut-demo').hidden, false);
  const report = await demo.window.shortcutDemo.verify();
  assert.equal(report.passed, true, JSON.stringify(report));
  assert.equal(report.results.length, 9);
  assert.equal(demo.calls.some(call => ['shortcut.bind', 'shortcut.update', 'shortcut.unbind'].includes(call.key)), false);
  const data = {documentGeneration: 7, invocationId: 'native-1', bindingId: 'demo.interpretation',
    actionId: 'web.toggleInterpretation', expiresAt: new Date(Date.now() + 10000).toISOString()};
  await demo.message({key: 'shortcut.fired', data});
  assert.equal(demo.calls.filter(call => call.key === 'shortcut.complete').length, 1);
  const events = JSON.parse(demo.element('#shortcut-events').textContent);
  assert.equal(events.counts.native, 1);
  assert.equal(events.events.at(-1).focused, false);
  assert.equal(events.events.at(-1).visibility, 'hidden');
  await demo.message({key: 'shortcut.fired', data});
  assert.equal(demo.calls.filter(call => call.key === 'shortcut.complete').length, 1);
  await demo.message({key: 'shortcut.fired', data: {...data, invocationId: 'stale', documentGeneration: 6}});
  assert.equal(demo.calls.filter(call => call.key === 'shortcut.complete').length, 1);
  await demo.message({key: 'shortcut.fired', data: {...data, invocationId: 'expired', expiresAt: '2000-01-01T00:00:00Z'}});
  assert.equal(demo.calls.at(-1).data.status, 'skipped');

  const unavailable = fixture(true, false);
  await tick();
  assert.equal(unavailable.element('#shortcut-native-option').disabled, true);
  assert.equal((await unavailable.window.shortcutDemo.verify()).passed, true);
  console.log('Shortcut demo: Debug gating, 9 isolated simulated scenarios, native handshake, hidden/unfocused execution, stale/duplicate/expired events and unavailable backend passed');
})().catch(error => { console.error(error); process.exitCode = 1; });
