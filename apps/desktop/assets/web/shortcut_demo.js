(() => {
  'use strict';
  // Never enabled by a query string or localStorage; set by the Debug host.
  if (window.__INTERPRETER_DEBUG__ !== true) return;
  const section = document.querySelector('#shortcut-demo');
  if (!section) return;
  section.hidden = false;
  const $ = id => document.querySelector(`#shortcut-${id}`);
  const clone = value => JSON.parse(JSON.stringify(value));
  const fault = (code, message = code) => Object.assign(new Error(message), {code});
  const actions = ['web.toggleInterpretation', 'web.toggleSubtitle'];
  const ids = ['demo.interpretation', 'demo.subtitle'];
  const logs = [];
  const counts = {simulated: 0, native: 0};
  const states = {simulated: {}, native: {}};
  let counter = 0, nativeGeneration = null, nativeAvailable = false;
  let busy = false, recording = false, closing = false;
  let recordingTimer;
  const seen = new Set();
  const operationId = () => window.crypto?.randomUUID?.() ?? `demo-${Date.now()}-${++counter}`;
  const text = key => webI18n.t(key);
  const display = value => { $('output').textContent = JSON.stringify(value, null, 2); };
  function log(value) {
    logs.push({at: new Date().toISOString(), ...value});
    if (logs.length > 50) logs.shift();
    $('events').textContent = JSON.stringify({counts, states, events: logs}, null, 2);
  }
  function errorMessage(error) {
    const keys = {SHORTCUT_CONFLICT: 'shortcutConflict', HOTKEY_UNAVAILABLE: 'shortcutOccupied',
      PERSISTENCE_FAILED: 'shortcutSaveFailed', REVISION_CONFLICT: 'shortcutRevision',
      UNSUPPORTED_KEY: 'shortcutInvalidKey', WEB_NOT_READY: 'shortcutNotReady'};
    return keys[error.code] ? text(keys[error.code]) : `${error.code ?? 'ERROR'}: ${error.message}`;
  }

  // Contract simulator, isolated from the OS and native persisted settings.
  function createSimulator(saved = null) {
    let revision = saved?.revision ?? 0;
    let bindings = clone(saved?.bindings ?? []);
    let persisted = {revision, bindings: clone(bindings)};
    const operations = new Map();
    let failNext = null;
    function normalize(input) {
      const binding = clone(input);
      const modifiers = binding.key?.modifiers;
      if (!/^demo\.[A-Za-z][A-Za-z0-9_.-]{0,58}$/.test(binding.id) ||
          binding.scope !== 'global' || binding.lifetime !== 'application' ||
          binding.target !== 'business.main' || binding.action?.kind !== 'web' ||
          !actions.includes(binding.action.id)) throw fault('INVALID_REQUEST');
      if (!/^F([1-9]|1[0-9]|2[0-4])$/.test(binding.key?.code) || binding.key.code === 'F12' ||
          !Array.isArray(modifiers) || !modifiers.some(m => ['Control', 'Alt'].includes(m)) ||
          modifiers.some(m => !['Control', 'Alt', 'Shift'].includes(m)) || new Set(modifiers).size !== modifiers.length) {
        throw fault('UNSUPPORTED_KEY');
      }
      binding.key.modifiers = ['Control', 'Alt', 'Shift'].filter(m => modifiers.includes(m));
      return binding;
    }
    const snapshot = () => ({revision, bindings: bindings.map(binding => ({...clone(binding),
      registrationState: binding.enabled ? 'simulated' : 'disabled', deliveryState: 'simulated'}))});
    const conflicts = binding => bindings.filter(other => other.id !== binding.id &&
      JSON.stringify(other.key) === JSON.stringify(binding.key)).map(other =>
      ({bindingId: other.id, label: other.label, enabled: other.enabled}));
    return {
      kind: 'simulated', snapshot, export: () => clone(persisted),
      failNext(code) { failNext = code; },
      async call(key, data) {
        if (key === 'shortcut.list') return snapshot();
        if (key === 'shortcut.check') {
          const binding = normalize(data.binding);
          const matches = conflicts(binding);
          return {revision, normalizedKey: binding.key, conflicts: matches,
            canSubmit: matches.length === 0, systemAvailability: 'unknown'};
        }
        if (key === 'shortcut.retry') return snapshot();
        const fingerprint = JSON.stringify([key, data]);
        if (operations.has(data.operationId)) {
          const old = operations.get(data.operationId);
          if (old.fingerprint !== fingerprint) throw fault('INVALID_REQUEST');
          return clone(old.result);
        }
        if (data.expectedRevision !== revision) throw fault('REVISION_CONFLICT');
        let binding;
        const id = data.binding?.id ?? data.id;
        const previous = bindings.find(item => item.id === id);
        if (key === 'shortcut.bind' || key === 'shortcut.update') {
          binding = normalize(data.binding);
          if ((key === 'shortcut.bind') === !!previous) throw fault('INVALID_REQUEST');
        } else if (key === 'shortcut.setEnabled') {
          if (!previous) throw fault('INVALID_REQUEST');
          binding = {...clone(previous), enabled: data.enabled};
        } else if (key !== 'shortcut.unbind' || !previous) throw fault('INVALID_REQUEST');
        if (binding && conflicts(binding).length) throw fault('SHORTCUT_CONFLICT');
        if (failNext) { const code = failNext; failNext = null; throw fault(code); }
        bindings = bindings.filter(item => item.id !== id);
        if (binding) bindings.push(binding);
        revision++;
        persisted = {revision, bindings: clone(bindings)};
        const result = snapshot();
        operations.set(data.operationId, {fingerprint, result: clone(result)});
        return result;
      },
    };
  }

  let simulator = createSimulator();
  const nativeClient = interpreter.createClient('shortcutBridge');
  const native = {kind: 'native', call: (key, data) => nativeClient.call(key, data)};
  const selected = () => $('mode').value === 'native' ? native : simulator;
  const selectedId = () => ids[Number($('action').value)];
  function bindingFromForm() {
    const index = Number($('action').value);
    return {id: ids[index], label: text(index === 0 ? 'shortcutInterpretation' : 'shortcutSubtitle'),
      scope: 'global', lifetime: 'application', target: 'business.main',
      key: {code: $('code').value, modifiers: ['Control', 'Alt', 'Shift'].filter(m => $(m.toLowerCase()).checked)},
      action: {kind: 'web', id: actions[index], params: null}, enabled: true, trigger: 'keyDown', throttleMs: 300};
  }
  async function refresh(adapter = selected()) {
    const snapshot = await adapter.call('shortcut.list', null);
    if (adapter === selected()) $('bindings').textContent = JSON.stringify(snapshot, null, 2);
    return snapshot;
  }
  async function run(action) {
    if (busy) return;
    busy = true;
    const controls = [...section.querySelectorAll('button,select,input')];
    controls.forEach(element => { element.disabled = true; });
    try { display(await action()); }
    catch (error) {
      $('status').textContent = errorMessage(error);
      display({error: {code: error.code ?? null, message: errorMessage(error)}});
    } finally {
      busy = false;
      controls.forEach(element => { element.disabled = false; });
      $('record-input').readOnly = true;
      updateMode(false);
    }
  }
  function updateMode(showHint = true) {
    const isNative = selected().kind === 'native';
    $('native-option').disabled = !nativeAvailable;
    $('simulate-fire').disabled = isNative;
    $('restore').disabled = isNative;
    $('fault').disabled = isNative;
    if (showHint) $('status').textContent = text(isNative ? 'shortcutNativeHint' : 'shortcutSimulationHint');
  }
  async function execute(data, kind) {
    const seenKey = `${kind}:${data.invocationId}`;
    if (seen.has(seenKey)) return null;
    seen.add(seenKey);
    if (seen.size > 100) seen.delete(seen.values().next().value);
    if (!actions.includes(data.actionId)) return {status: 'failed', error: {code: 'ACTION_NOT_FOUND'}};
    if (!Number.isFinite(Date.parse(data.expiresAt)) || Date.now() > Date.parse(data.expiresAt)) {
      return {status: 'skipped', result: {reason: 'expired'}};
    }
    states[kind][data.actionId] = !states[kind][data.actionId];
    counts[kind]++;
    const result = {active: states[kind][data.actionId], count: counts[kind]};
    log({kind, bindingId: data.bindingId, invocationId: data.invocationId, actionId: data.actionId,
      focused: document.hasFocus(), visibility: document.visibilityState, result});
    return {status: 'succeeded', result};
  }
  // Installed at application level. Neither blur nor visibilitychange removes it.
  const off = interpreter.onMessage(async ({key, data}) => {
    if (key !== 'shortcut.fired' || data.documentGeneration !== nativeGeneration) return;
    try {
      const completion = await execute(data, 'native');
      if (completion) await native.call('shortcut.complete', {
        invocationId: data.invocationId, documentGeneration: data.documentGeneration, ...completion,
      });
    } catch (error) { log({kind: 'native', error: errorMessage(error)}); }
  });
  async function connect() {
    const capabilities = await native.call('shortcut.capabilities', null);
    if (!capabilities.available) {
      log({kind: 'native', initialization: await native.call('shortcut.list', null)});
      throw fault('BACKEND_UNAVAILABLE', 'See event history for initialization error');
    }
    let ready;
    // WebView load completion publishes the Dart session asynchronously.
    for (let attempt = 0; attempt < 20; attempt++) {
      try { ready = await native.call('shortcut.ready', {actionIds: actions}); break; }
      catch (error) {
        if (error.code !== 'WEB_NOT_READY' || attempt === 19) throw error;
        await new Promise(resolve => setTimeout(resolve, 100));
      }
    }
    nativeGeneration = ready.documentGeneration;
    await native.call('shortcut.activate', {documentGeneration: nativeGeneration});
    nativeAvailable = true;
    updateMode();
    log({kind: 'native', connected: true, capabilities});
    await refresh(native);
    return capabilities;
  }
  async function endRecording() {
    if (!recording) return;
    recording = false;
    clearTimeout(recordingTimer);
    if (nativeAvailable) {
      try { await native.call('shortcut.recording', {paused: false}); }
      catch (error) { log({kind: 'recording', error: errorMessage(error)}); }
    }
  }
  $('record').onclick = () => run(async () => {
    if (nativeAvailable) await native.call('shortcut.recording', {paused: true});
    recording = true;
    recordingTimer = setTimeout(endRecording, 14000);
    // Focus after run() re-enables controls.
    setTimeout(() => { if (!closing && recording) $('record-input').focus(); }, 0);
    return {recording: true};
  });
  $('record-input').onkeydown = event => {
    if (!recording) return;
    event.preventDefault();
    if (event.code === 'Escape') { void endRecording(); return; }
    if (!/^F([1-9]|1[0-9]|2[0-4])$/.test(event.code) || event.code === 'F12' ||
        event.metaKey || (!event.ctrlKey && !event.altKey)) {
      $('status').textContent = text('shortcutInvalidKey');
      return;
    }
    $('code').value = event.code;
    $('control').checked = event.ctrlKey;
    $('alt').checked = event.altKey;
    $('shift').checked = event.shiftKey;
    $('record-input').value = [event.ctrlKey && 'Ctrl', event.altKey && 'Alt', event.shiftKey && 'Shift', event.code].filter(Boolean).join('+');
    void endRecording();
  };
  $('record-input').onblur = endRecording;
  window.addEventListener('blur', endRecording); // Ends recording only; keeps global actions active.
  $('mode').onchange = () => run(async () => { await endRecording(); updateMode(); return refresh(); });
  $('connect').onclick = () => run(async () => {
    const capabilities = await connect();
    $('mode').value = 'native';
    updateMode();
    await refresh();
    return capabilities;
  });
  $('refresh').onclick = () => run(() => refresh());
  $('check').onclick = () => run(async () => {
    const adapter = selected(), state = await refresh(adapter);
    const result = await adapter.call('shortcut.check', {binding: bindingFromForm(), expectedRevision: state.revision});
    $('status').textContent = result.canSubmit ? text('shortcutPrecheck') : text('shortcutConflict');
    return result;
  });
  $('save').onclick = () => run(async () => {
    const adapter = selected(), snapshot = await refresh(adapter), binding = bindingFromForm();
    const key = snapshot.bindings.some(item => item.id === binding.id) ? 'shortcut.update' : 'shortcut.bind';
    try {
      const result = await adapter.call(key, {binding, expectedRevision: snapshot.revision, operationId: operationId()});
      $('status').textContent = text(adapter.kind === 'native' ? 'shortcutSaved' : 'shortcutSimSaved');
      await refresh(adapter);
      return result;
    } catch (error) { await refresh(adapter); throw error; }
  });
  for (const [button, key] of [['enable', 'shortcut.setEnabled'], ['delete', 'shortcut.unbind']]) {
    $(button).onclick = () => run(async () => {
      const adapter = selected(), snapshot = await refresh(adapter);
      const binding = snapshot.bindings.find(item => item.id === selectedId());
      if (!binding) throw fault('INVALID_REQUEST', text('shortcutSelectSaved'));
      const result = await adapter.call(key, {id: binding.id, enabled: !binding.enabled,
        expectedRevision: snapshot.revision, operationId: operationId()});
      await refresh(adapter);
      return result;
    });
  }
  $('retry').onclick = () => run(async () => {
    await selected().call('shortcut.retry', {id: selectedId()}); return refresh();
  });
  $('fault').onclick = () => {
    simulator.failNext($('failure').value);
    display({simulatedNextFailure: $('failure').value});
  };
  $('restore').onclick = () => run(async () => {
    simulator = createSimulator(simulator.export());
    return refresh();
  });
  $('simulate-fire').onclick = () => run(async () => {
    const state = await simulator.call('shortcut.list', null);
    const binding = state.bindings.find(item => item.id === selectedId() && item.enabled);
    if (!binding) throw fault('INVALID_REQUEST', text('shortcutSelectSaved'));
    return execute({invocationId: operationId(), bindingId: binding.id, actionId: binding.action.id,
      expiresAt: new Date(Date.now() + 2000).toISOString()}, 'simulated');
  });

  async function verify() {
    const adapter = createSimulator(); // Never touches the user's selected adapter.
    const results = [];
    let sequence = 0;
    const binding = {...bindingFromForm(), id: ids[0], key: {code: 'F9', modifiers: ['Control', 'Shift']}};
    const write = async (key, data) => adapter.call(key, {expectedRevision: adapter.snapshot().revision,
      operationId: `suite-${++sequence}`, ...data});
    const expectCode = async (code, action) => {
      try { await action(); throw new Error(`Expected ${code}`); }
      catch (error) { if (error.code !== code) throw error; }
    };
    const test = async (name, action) => {
      try { await action(); results.push({name, passed: true}); }
      catch (error) { results.push({name, passed: false, error: error.message}); }
    };
    await test('bind', () => write('shortcut.bind', {binding}));
    await test('duplicate-combination', () => expectCode('SHORTCUT_CONFLICT', () => write('shortcut.bind', {
      binding: {...binding, id: ids[1], key: {code: 'F9', modifiers: ['Shift', 'Control']}}})));
    await test('system-conflict-retains-old-key', async () => {
      adapter.failNext('HOTKEY_UNAVAILABLE');
      await expectCode('HOTKEY_UNAVAILABLE', () => write('shortcut.update', {binding: {...binding, key: {code: 'F10', modifiers: ['Control']}}}));
      if (adapter.snapshot().bindings[0].key.code !== 'F9') throw new Error('Old key changed');
    });
    await test('persistence-failure-rollback', async () => {
      const before = JSON.stringify(adapter.export());
      adapter.failNext('PERSISTENCE_FAILED');
      await expectCode('PERSISTENCE_FAILED', () => write('shortcut.unbind', {id: binding.id}));
      if (JSON.stringify(adapter.export()) !== before) throw new Error('Saved settings changed');
    });
    await test('revision-conflict', () => expectCode('REVISION_CONFLICT', () => adapter.call('shortcut.unbind', {
      id: binding.id, expectedRevision: -1, operationId: 'stale'})));
    await test('disabled-keeps-configuration-reservation', async () => {
      await write('shortcut.setEnabled', {id: binding.id, enabled: false});
      await expectCode('SHORTCUT_CONFLICT', () => write('shortcut.bind', {binding: {...binding, id: ids[1]}}));
    });
    await test('restart-restores-disabled-setting', async () => {
      const restored = createSimulator(adapter.export());
      if (restored.snapshot().bindings[0].enabled !== false) throw new Error('Enable state lost');
    });
    await test('reserved-key', () => expectCode('UNSUPPORTED_KEY', () => write('shortcut.update', {
      binding: {...binding, key: {code: 'F12', modifiers: ['Control']}}})));
    await test('delete', async () => {
      await write('shortcut.unbind', {id: binding.id});
      if (adapter.snapshot().bindings.length) throw new Error('Binding not deleted');
    });
    const report = {kind: 'simulated', passed: results.every(result => result.passed), results};
    log(report);
    return report;
  }
  $('verify').onclick = () => run(verify);
  window.addEventListener('pagehide', () => { closing = true; void endRecording(); off(); }, {once: true});
  window.shortcutDemo = {createSimulator, verify, connect, execute};
  updateMode();
  void refresh().catch(error => display({error: errorMessage(error)}));
  // Reconnect persisted native bindings after refresh; never auto-bind defaults.
  void connect().catch(error => {
    nativeAvailable = false;
    updateMode();
    log({kind: 'native', connected: false, hint: text('shortcutNativeUnavailable'), code: error.code ?? null});
  });
})();
