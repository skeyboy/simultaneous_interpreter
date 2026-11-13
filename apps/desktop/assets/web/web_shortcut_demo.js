(() => {
  'use strict';
  if (window.__INTERPRETER_DEBUG__ !== true) return;
  const section = document.querySelector('#web-shortcut-demo');
  if (!section) return;
  section.hidden = false;
  const editor = document.querySelector('#web-shortcut-config');
  const output = document.querySelector('#web-shortcut-output');
  const events = document.querySelector('#web-shortcut-events');
  const storageKey = 'web-shortcut-demo:v1';
  const received = [];
  let configuration = {enabled: false, bindings: [
    {action: 'demo.webAction', modifiers: [], keys: ['F20']},
  ]};
  try { configuration = JSON.parse(localStorage.getItem(storageKey)) ?? configuration; } catch {}
  editor.value = JSON.stringify(configuration, null, 2);
  let queue = Promise.resolve(), active = false, disposed = false, latest = 0;
  function apply(payload, save = false) {
    const request = ++latest;
    active = false;
    const copy = JSON.parse(JSON.stringify(payload));
    if (save) {
      configuration = copy;
      try { localStorage.setItem(storageKey, JSON.stringify(copy)); } catch {}
    }
    const operation = queue.then(async () => {
      await interpreter.ready();
      const result = await window.flutter_inappwebview.callHandler('interpreterSetShortcuts', copy);
      if (!disposed && request === latest) active = result?.success === true && copy.enabled;
      output.textContent = JSON.stringify(result, null, 2);
      return result;
    });
    queue = operation.catch(error => { output.textContent = String(error); });
    return operation;
  }
  const off = interpreter.onMessage(({key, data}) => {
    if (disposed || !active || key !== 'interpreterShortcut' ||
        !Array.isArray(configuration?.bindings) ||
        !configuration.bindings.some(binding => binding.action === data?.action)) return;
    received.push({action: data.action, focused: document.hasFocus(), visibility: document.visibilityState});
    events.textContent = JSON.stringify(received.slice(-50), null, 2);
  });
  document.querySelector('#web-shortcut-apply').onclick = () => {
    try { void apply(JSON.parse(editor.value), true).catch(() => {}); }
    catch (error) { output.textContent = String(error); }
  };
  document.querySelector('#web-shortcut-pause').onclick = () => {
    configuration.enabled = !configuration.enabled;
    editor.value = JSON.stringify(configuration, null, 2);
    void apply(configuration, true).catch(() => {});
  };
  const editable = target => Boolean(target?.closest?.('input,textarea,select,[contenteditable="true"]'));
  window.addEventListener('focusin', event => {
    if (editable(event.target)) void apply({...configuration, enabled: false}).catch(() => {});
  });
  window.addEventListener('focusout', event => {
    if (!editable(event.relatedTarget)) void apply(configuration).catch(() => {});
  });
  window.addEventListener('pagehide', () => {
    disposed = true; active = false; off();
    void apply({...configuration, enabled: false}).catch(() => {});
  }, {once: true});
  const ready = apply(configuration);

  // Opt-in real integration automation calls a Debug-only native SendInput
  // endpoint. Ordinary demo usage never calls this endpoint.
  async function verifyNative() {
    await ready;
    const savedConfiguration = JSON.parse(JSON.stringify(configuration));
    const savedStorage = localStorage.getItem(storageKey);
    const deliveryStart = received.length;
    const checks = [];
    const check = (ok, name) => { if (!ok) throw new Error(name); checks.push(name); };
    const tick = () => new Promise(resolve => setTimeout(resolve, 150));
    const state = () => window.flutter_inappwebview.callHandler('webShortcutSmoke', 'state');
    const press = async codes => {
      await window.flutter_inappwebview.callHandler('webShortcutSmoke', codes);
      await tick();
    };
    const single = {enabled: true, bindings: [{action: 'arbitrary.from.web', modifiers: [], keys: ['F20']}]};
    try {
      check((await apply(single, true)).success, 'initial registration');
      let count = received.length;
      await press([0x83, 0x83, -0x83]); // F20 + repeat + release
      check(received.length === count + 1 && received.at(-1).action === 'arbitrary.from.web', 'native key to JS action, no repeat');
      check((await apply({...single, bindings: [{action: 'changed.action', modifiers: [], keys: ['F21']}]}, true)).success, 'update');
      count = received.length;
      await press([0x83, -0x83]);
      check(received.length === count, 'old key released');
      await press([0x84, -0x84]);
      check(received.at(-1).action === 'changed.action' && received.length === count + 1, 'new key active');
      // The smoke app can run behind another window. Script the DOM focus
      // notifications without bringing the native window to the foreground.
      editor.dispatchEvent(new FocusEvent('focusin', {bubbles: true}));
      await queue;
      check((await state()).active === false, 'scripted input focus releases native hook');
      editor.dispatchEvent(new FocusEvent('focusout', {bubbles: true, relatedTarget: null}));
      await queue;
      check((await state()).active === true, 'scripted input blur restores native hook');
      await apply({...configuration, enabled: false}, true);
      check((await state()).active === false && (await state()).reservations === 0, 'pause releases native resources');
      count = received.length;
      await press([0x84, -0x84]);
      check(received.length === count, 'pause');
      const pair = {enabled: true, bindings: [{action: 'pair.action', modifiers: [], keys: ['F22', 'F23']}]};
      check((await apply(pair, true)).success, 'two ordinary keys registration');
      await press([0x85, 0x86, 0x86, -0x86, -0x85]);
      check(received.length === count + 1 && received.at(-1).action === 'pair.action', 'two ordinary keys no repeats');
      const partial = await apply({enabled: true, bindings: [
        {action: 'partial', modifiers: [], keys: ['F20']},
        {action: 'reserved', modifiers: [], keys: ['F12']},
      ]}, true);
      check(partial.success === false && partial.errors[0].reason === 'reserved_by_system', 'native reserved key failure');
      check((await state()).active === false && (await state()).reservations === 0, 'batch failure releases old and partial native registrations');
      const failed = await apply({enabled: true, bindings: [{action: 'bad', modifiers: [], keys: ['Unknown']}]}, true);
      check(failed.success === false, 'unsupported key failure');
      count = received.length;
      await press([0x85, 0x86, -0x86, -0x85]);
      check(received.length === count, 'failure clears previous keys');
      return {passed: true, checks, deliveries: received.slice(deliveryStart)};
    } finally {
      await apply({enabled: false, bindings: []});
      configuration = savedConfiguration;
      if (savedStorage === null) localStorage.removeItem(storageKey);
      else localStorage.setItem(storageKey, savedStorage);
      editor.value = JSON.stringify(configuration, null, 2);
    }
  }
  window.webShortcutDemo = {apply, ready, received, verifyNative};
  void ready.catch(() => {});
})();
