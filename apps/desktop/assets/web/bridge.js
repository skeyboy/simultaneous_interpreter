(() => {
  const ready = () => new Promise((resolve, reject) => {
    if (window.flutter_inappwebview?.callHandler) return resolve();
    const timer = setTimeout(() => {
      window.removeEventListener('flutterInAppWebViewPlatformReady', onReady);
      reject(new Error('Bridge unavailable'));
    }, 10000);
    function onReady() { clearTimeout(timer); resolve(); }
    window.addEventListener('flutterInAppWebViewPlatformReady', onReady, {once:true});
  });
  function createClient(handlerName = 'interpreterBridge') {
    if (typeof handlerName !== 'string' || !/^[a-zA-Z][a-zA-Z0-9_.-]{0,63}$/.test(handlerName)) throw new TypeError('Invalid handlerName');
    return Object.freeze({
      ready, createClient,
      async call(key, data = {}) {
        if (typeof key !== 'string' || !key.trim()) throw new TypeError('Expected key');
        const message = JSON.parse(JSON.stringify({key, data}));
        await ready();
        const response = await window.flutter_inappwebview.callHandler(handlerName, message);
        if (!response || typeof response.ok !== 'boolean') throw new Error('Invalid handler response');
        if (!response.ok) {
          const error = new Error(`${response.error.code}: ${response.error.message}`);
          error.code = response.error.code;
          throw error;
        }
        return response.result;
      },
      invoke(data = {}) { return this.call('invoke', data); },
      onMessage(listener) {
        const callback = event => listener(event.detail);
        window.addEventListener('receiveFlutter', callback);
        return () => window.removeEventListener('receiveFlutter', callback);
      }
    });
  }
  window.interpreter = createClient();
})();
