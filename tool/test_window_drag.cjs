const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const dart = fs.readFileSync('modules/webview/lib/src/window_drag_script.dart', 'utf8');
const source = dart.match(/const windowDragScript = r'''([\s\S]*?)''';/)[1];
const listeners = new Map();
const calls = [];
class Element {
  constructor(tag = 'div', options = {}) {
    Object.assign(this, {tag, scrollHeight: 10, clientHeight: 10, scrollWidth: 10, clientWidth: 10,
      overflowX: 'visible', overflowY: 'visible'}, options);
  }
  matches(selector) { return this.interactive || selector.split(',').includes(this.tag); }
}
const document = {addEventListener(name, fn) { listeners.set(name, fn); }};
const window = {addEventListener(name, fn) { listeners.set(name, fn); },
  getSelection: () => ({removeAllRanges() {}}),
  flutter_inappwebview: {callHandler: name => { calls.push(name); return Promise.resolve(null); }}};
window.top = window;
vm.runInNewContext(source, {window, document, Element, getComputedStyle: e => e, console});
const makeEvent = (path, overrides = {}) => ({pointerType: 'mouse', button: 0, buttons: 1, pointerId: 1,
  screenX: 0, screenY: 0, composedPath: () => path, preventDefault() {}, stopPropagation() {}, ...overrides});
function drag(path, overrides = {}) {
  listeners.get('pointerdown')(makeEvent(path, overrides));
  listeners.get('pointermove')(makeEvent(path, {...overrides, screenX: 10}));
  listeners.get('pointermove')(makeEvent(path, {...overrides, screenX: 30}));
  listeners.get('pointerup')();
}
drag([new Element()]);
assert.deepEqual(calls, ['__interpreterWindowDrag']);
for (const tag of ['button', 'input', 'textarea', 'select', 'a', 'label']) drag([new Element('span'), new Element(tag)]);
drag([new Element('div', {interactive: true})]);
drag([new Element('span'), new Element('div', {scrollHeight: 100, overflowY: 'auto'})]);
drag([new Element('div', {scrollWidth: 100, overflowX: 'scroll'})]);
drag([new Element()], {button: 2, buttons: 2});
drag([new Element()], {pointerType: 'touch'});
assert.equal(calls.length, 1);
listeners.get('pointerdown')(makeEvent([new Element()]));
listeners.get('pointermove')(makeEvent([new Element()], {screenX: 3}));
assert.equal(calls.length, 1);
listeners.get('blur')();
listeners.get('pointermove')(makeEvent([new Element()], {screenX: 30}));
assert.equal(calls.length, 1);
// Script reinjection must not replace event listeners or start duplicate drags.
const original = listeners.get('pointerdown');
vm.runInNewContext(source, {window, document, Element, getComputedStyle: e => e, console});
assert.equal(listeners.get('pointerdown'), original);
console.log('Window drag tests passed: threshold, controls, scrolling, pointer type, cancellation and reinjection');
