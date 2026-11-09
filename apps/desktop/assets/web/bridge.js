(() => {
  const clients = new Map();
  const ready = () => new Promise((resolve, reject) => {
    if (window.flutter_inappwebview?.callHandler) return resolve();
    const timer = setTimeout(() => { window.removeEventListener('flutterInAppWebViewPlatformReady', onReady); reject(new Error('Bridge unavailable')); }, 10000);
    function onReady() { clearTimeout(timer); resolve(); }
    window.addEventListener('flutterInAppWebViewPlatformReady', onReady, {once:true});
  });
  function createClient(handlerName = 'interpreterBridge') {
    if (typeof handlerName !== 'string' || !/^[a-zA-Z][a-zA-Z0-9_.-]{0,63}$/.test(handlerName)) throw new Error('Invalid handlerName');
    if (clients.has(handlerName)) return clients.get(handlerName);
    let sequence = 0;
    const handlers = new Map();
    const client = Object.freeze({
    handlerName,
    createClient,
    invoke(params = null) { return client.call('invoke', params); },
    ready,
    async call(method, params = null) {
      if (typeof method !== 'string' || !method.trim()) throw new TypeError('Expected method name');
      params = JSON.parse(JSON.stringify(params));
      await ready();
      const id = `web-${handlerName}-${++sequence}`;
      let timer;
      try {
        const response = await Promise.race([
          window.flutter_inappwebview.callHandler(handlerName, {version:1,type:'request',handlerName,id,method,params}),
          new Promise((_, reject) => { timer = setTimeout(() => reject(new Error('RPC timeout')), 20000); })
        ]);
        if (!response || response.version !== 1 || response.id !== id || typeof response.ok !== 'boolean') throw new Error('Invalid response');
        if (response.handlerName != null && response.handlerName !== handlerName) throw new Error('Handler response mismatch');
        if (!response.ok) {
          if (typeof response.error?.code !== 'string' || typeof response.error?.message !== 'string') throw new Error('Invalid response');
          const error = new Error(`${response.error.code}: ${response.error.message}`);
          error.code = response.error.code;
          throw error;
        }
        return response.result;
      } finally { clearTimeout(timer); }
    },
    register(method, handler) {
      if (typeof method !== 'string' || !method.trim() || typeof handler !== 'function') throw new TypeError('Expected method name and callback');
      if (handlers.has(method)) throw new Error('Duplicate method');
      handlers.set(method, handler);
      let registered = true;
      return () => {
        if (!registered) return false;
        registered = false;
        return handlers.delete(method);
      };
    },
    async receive(message) {
      if (message?.version !== 1 || message.type !== 'request' ||
          typeof message.id !== 'string' || !message.id || typeof message.method !== 'string' || !message.method.trim() ||
          (message.handlerName != null && message.handlerName !== handlerName)) return;
      const response = {version:1, type:'response', handlerName, id:message.id};
      let timer;
      try {
        const handler = handlers.get(message.method);
        if (!handler) { response.ok = false; response.error = {code:'METHOD_NOT_FOUND',message:'Unknown method'}; }
        else {
          response.result = (await Promise.race([
            Promise.resolve().then(() => handler(message.params ?? null)),
            new Promise((_, reject) => { timer = setTimeout(() => reject(new Error('Handler timeout')), 15000); })
          ])) ?? null;
          JSON.stringify(response.result);
          response.ok = true;
        }
      } catch (_) {
        delete response.result;
        response.ok = false;
        response.error = {code:'HANDLER_ERROR',message:'JS handler failed or timed out'};
      } finally { clearTimeout(timer); }
      await ready();
      return window.flutter_inappwebview.callHandler(handlerName, response);
    },
    onEvent(listener) {
      const callback = event => {
        if ((event.detail?.handlerName ?? 'interpreterBridge') === handlerName) listener(event.detail);
      };
      window.addEventListener('interpreter:event', callback);
      return () => window.removeEventListener('interpreter:event', callback);
    }
    });
    clients.set(handlerName, client);
    return client;
  }
  window.interpreterBridge = Object.freeze({client:createClient, receive:(handlerName,message) => createClient(handlerName).receive(message)});
  window.interpreter = createClient();
})();
