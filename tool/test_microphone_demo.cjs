const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync('apps/desktop/assets/web/microphone_demo.js', 'utf8');
function fixture(getUserMedia) {
  const elements = new Map();
  const timers = new Map();
  let id = 0;
  const window = {isSecureContext: true, addEventListener() {}};
  vm.runInNewContext(source, {webI18n: {t: key => key, setText: (element, key) => { element.textContent = key; }}, window, navigator: {mediaDevices: {getUserMedia}},
    document: {querySelector(selector) {
      if (!elements.has(selector)) elements.set(selector, {dataset: {}});
      return elements.get(selector);
    }}, setTimeout(fn, ms) { timers.set(++id, {fn, ms}); return id; },
    clearTimeout(key) { timers.delete(key); }, cancelAnimationFrame() {},
  });
  return {demo: window.microphoneDemo, elements, timers};
}
function device() {
  const track = {readyState: 'live', label: 'test microphone', enabled: true, muted: false,
    stop() { this.readyState = 'ended'; }, getSettings() { return {sampleRate: 48000}; }, addEventListener() {}};
  return {track, stream: {getTracks: () => [track], getAudioTracks: () => [track]}};
}
const tick = () => new Promise(resolve => setImmediate(resolve));
(async () => {
  const first = device();
  const f = fixture(async constraints => {
    assert.equal(constraints.audio, true);
    assert.equal(constraints.video, false);
    return first.stream;
  });
  const verification = f.demo.verify();
  await tick();
  assert.equal(first.track.readyState, 'live');
  assert.equal(f.elements.get('#microphone-start').disabled, true);
  [...f.timers.values()].find(t => t.ms === 2000).fn();
  const result = await verification;
  assert.equal(result.passed, true);
  assert.equal(result.stopped, true);
  assert.equal(first.track.readyState, 'ended');
  assert.equal(f.elements.get('#microphone-start').disabled, false);

  let grant;
  const late = device();
  const cancelled = fixture(() => new Promise(resolve => { grant = resolve; }));
  const pending = cancelled.demo.start();
  cancelled.demo.stop();
  grant(late.stream);
  await pending;
  assert.equal(late.track.readyState, 'ended');
  assert.equal(cancelled.demo.getReport().passed, false);

  const denied = fixture(async () => { throw Object.assign(new Error('denied'), {name: 'NotAllowedError'}); });
  assert.equal((await denied.demo.verify()).error, 'NotAllowedError');
  assert.equal(denied.elements.get('#microphone-start').disabled, false);

  let lateGrant;
  const timeoutDevice = device();
  const timedOut = fixture(() => new Promise(resolve => { lateGrant = resolve; }));
  const waiting = timedOut.demo.verify();
  [...timedOut.timers.values()].find(t => t.ms === 70000).fn();
  assert.equal((await waiting).error, 'TimeoutError');
  lateGrant(timeoutDevice.stream);
  await tick();
  assert.equal(timeoutDevice.track.readyState, 'ended');
  console.log('Microphone demo: automatic release, cancellation, denial and late grant after timeout passed');
})();
