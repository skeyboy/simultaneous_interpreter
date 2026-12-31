/// Web checks and starts downloads; the app installs verified packages automatically.
/// This namespaced API does not replace callHandler or the existing Android hook.
const appUpdateWebClientScript = r'''
(() => {
  if (window !== window.top || window.interpreterAppUpdate) return;
  const call = (name, ...args) => {
    const bridge = window.flutter_inappwebview;
    const normalize = error => {
      if (!error?.code) {
        const match = String(error?.message || error).match(/\b([A-Z][A-Z0-9_]{2,})\b/);
        if (match && error && typeof error === 'object') error.code = match[1];
      }
      throw error;
    };
    if (!bridge?.callHandler) return Promise.reject(Object.assign(new Error('BRIDGE_NOT_READY'),{code:'BRIDGE_NOT_READY'}));
    try { return Promise.resolve(bridge.callHandler(name, ...args)).catch(normalize); }
    catch(error) { return Promise.reject(error).catch(normalize); }
  };
  const listeners = new Set();
  let task = null;
  function accept(next) {
    if (!next?.taskId) return next;
    if (task?.taskId === next.taskId && task.revision >= next.revision) return task;
    task = next;
    for (const listener of listeners) {
      try { listener(next); } catch(error) { console.error('Update state listener failed',error); }
    }
    return next;
  }
  window.addEventListener('receiveFlutter', event => {
    if (event.detail?.key === 'appUpdateStatus') accept(event.detail.data);
  });
  const command = async data => accept(await call('appUpdate', data));
  window.interpreterAppUpdate = Object.freeze({
    version: () => call('getFlutterVersion'),
    subscribe: async listener => {
      listeners.add(listener);
      try {
        const state = await command({action:'subscribe'});
        if (state?.taskId) listener(state);
      } catch (error) { listeners.delete(listener); throw error; }
      return () => {
        listeners.delete(listener);
        if (!listeners.size) void command({action:'unsubscribe'}).catch(() => {});
      };
    },
    // endpoint must return the release schema documented by this module.
    // Standard fetch keeps browser CORS, TLS and authentication protections.
    check: async endpoint => {
      const version = await call('getFlutterVersion');
      const url = new URL(endpoint, location.href);
      if (url.protocol !== 'https:' && !(url.protocol === 'http:' &&
          ['localhost','127.0.0.1','[::1]'].includes(url.hostname))) {
        throw new Error('UNTRUSTED_CHECK_URL');
      }
      for (const name of ['platform','osArch','processArch','version','buildNumber','appMode','updateEnvironment','packageLayout']) {
        if (version[name] != null) url.searchParams.set(name, String(version[name]));
      }
      url.searchParams.set('channel', version.updateChannel || 'stable');
      const response = await fetch(url, {cache:'no-store', credentials:'same-origin'});
      if (!response.ok) throw new Error('UPDATE_CHECK_FAILED: ' + response.status);
      const body = await response.json();
      const release = body.result || body;
      if (body.code != null && body.code !== 0) throw new Error('UPDATE_CHECK_FAILED');
      // Decode only for UI display here; the native verifier establishes trust.
      let displayVersion = release.version || release.versionNumber;
      if (!displayVersion && release.signedManifest?.payloadBase64) {
        const bytes = Uint8Array.from(atob(release.signedManifest.payloadBase64), ch => ch.charCodeAt(0));
        displayVersion = JSON.parse(new TextDecoder().decode(bytes)).version;
      }
      return {...release, version:displayVersion};
    },
    download: (release, operationId) => command({action:'download',
      url:release.url || release.download?.url, key:release.key || release.version || release.versionNumber,
      ...((release.sha256 ?? release.download?.sha256) != null ?
        {sha256:release.sha256 ?? release.download.sha256} : {}),
      ...(release.signedManifest ? {signedManifest:release.signedManifest} : {}), operationId}),
    command,
    getState: () => command({action:'getState'}),
    pause: taskId => command({action:'pause',taskId}),
    resume: (taskId,url) => command({action:'resume',taskId,...(url ? {url} : {})}),
    cancel: taskId => command({action:'cancel',taskId}),
    // Legacy helpers: defer is rejected by auto-install hosts; install retries
    // a blocked/cancelled installation and is never required after download.
    defer: taskId => command({action:'defer',taskId}),
    install: (taskId,key,operationId) => command({action:'install',taskId,key,operationId})
  });
})();
''';
