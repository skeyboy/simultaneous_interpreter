(() => {
  if (window.__INTERPRETER_DEBUG__ !== true) return;
  window.appUpdateSmoke = {async verify() {
    await interpreter.ready();
    let versionEvent = null;
    const listener = event => {
      if (event.detail?.key === 'version') versionEvent = event.detail.data;
    };
    window.addEventListener('receiveFlutter',listener);
    try {
      const info = await window.flutter_inappwebview.callHandler('getFlutterVersion');
      let sourceRejected = false;
      try { await window.flutter_inappwebview.callHandler('appUpdate',{action:'getState'}); }
      catch(error) { sourceRejected = String(error).includes('UNTRUSTED_SOURCE'); }
      const passed = info.platform === 'windows' && /^\d+\.\d+\.\d+$/.test(info.version) &&
        typeof info.build === 'string' && Number.isInteger(info.buildNumber) &&
        info.capabilities.supportsInstallCommand === true && info.helperAvailable === true &&
        versionEvent?.version === info.version && sourceRejected &&
        typeof window.interpreterAppUpdate?.install === 'function';
      return {passed,info,versionEvent,sourceRejected};
    } finally { window.removeEventListener('receiveFlutter',listener); }
  }};
})();
