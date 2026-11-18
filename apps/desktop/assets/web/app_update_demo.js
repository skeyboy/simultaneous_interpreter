(() => {
  if (window.__INTERPRETER_DEBUG__ !== true) return;
  const section = document.getElementById('app-update-demo');
  if (!section) return;
  section.hidden = false;
  const byId = id => document.getElementById(id);
  const output = byId('app-update-output');
  const progress = byId('app-update-progress');
  const status = byId('app-update-state');
  const start = byId('app-update-download');
  let task = null;
  let requestPending = false;
  let operationId;
  let lastRequest;
  const active = new Set(['queued','downloading','verifying','readyToInstall','preparingInstall','installerLaunched']);
  function render(next) {
    if (!next?.taskId) { status.textContent = '尚无更新任务'; return; }
    if (task?.taskId === next.taskId && task.revision >= next.revision) return;
    task = next;
    if (['failed','cancelled','installed','installationCompleted'].includes(next.state)) operationId = null;
    progress.value = Number(next.progress) || 0;
    status.textContent = `${next.state} · ${progress.value.toFixed(1)}%${next.error ? ' · ' + next.error.code + ': ' + next.error.message : ''}`;
    output.textContent = JSON.stringify(next, null, 2);
    start.disabled = requestPending || active.has(next.state);
    console.info('[UpdateDemo] state', next.state, next.taskId, next.error?.code || '');
  }
  const call = async data => {
    await window.interpreter.ready();
    return window.flutter_inappwebview.callHandler('appUpdate', data);
  };
  window.addEventListener('receiveFlutter', event => {
    if (event.detail?.key === 'appUpdateStatus') render(event.detail.data);
  });
  byId('app-update-read').addEventListener('click', async () => {
    try { render(await call({action:'getState'})); }
    catch(error) { status.textContent = String(error); }
  });
  byId('app-update-logs').addEventListener('click', async () => {
    try { await window.interpreter.createClient('windowBridge').call('window.openLogs'); }
    catch(error) { status.textContent = String(error); }
  });
  start.addEventListener('click', async () => {
    if (requestPending) return;
    requestPending = true; start.disabled = true;
    try {
      const input = {url:byId('app-update-url').value.trim(),key:byId('app-update-version').value.trim()};
      const request = JSON.stringify(input);
      if (!operationId || request !== lastRequest) { operationId = crypto.randomUUID(); lastRequest = request; }
      console.info('[UpdateDemo] download requested', input.url, input.key);
      render(await call({...input, operationId}));
    } catch(error) {
      status.textContent = String(error);
      console.error('[UpdateDemo] request failed', String(error));
    } finally { requestPending = false; start.disabled = active.has(task?.state); }
  });
  (async () => {
    try {
      await window.interpreter.ready();
      const version = await window.flutter_inappwebview.callHandler('getFlutterVersion');
      byId('app-update-version-info').textContent = JSON.stringify(version, null, 2);
      render(await call({action:'subscribe'}));
      console.info('[UpdateDemo] asset page ready', version.version, version.platform);
    } catch(error) { status.textContent = String(error); start.disabled = false; }
  })();
})();
