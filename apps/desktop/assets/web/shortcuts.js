/* General shortcut client. Uses the existing bridge; never installs DOM hotkeys. */
(() => {
  'use strict';
  window.InterpreterShortcuts = {
    async attach({actions, client = interpreter.createClient('shortcutBridge'), onStatus = () => {}}) {
      const handlers = new Map(Object.entries(actions));
      const seen = new Set(), running = new Set();
      let generation = null, disposed = false;
      const off = interpreter.onMessage(async ({key, data}) => {
        if (disposed) return;
        if (key === 'shortcut.changed' || key === 'shortcut.status') {
          onStatus({key, data}); return;
        }
        if (key !== 'shortcut.fired' || data.documentGeneration !== generation || seen.has(data.invocationId)) return;
        seen.add(data.invocationId);
        if (seen.size > 200) seen.delete(seen.values().next().value);
        const handler = handlers.get(data.actionId);
        let completion;
        if (!handler || running.has(data.actionId) || !Number.isFinite(Date.parse(data.expiresAt)) || Date.now() > Date.parse(data.expiresAt)) {
          completion = {status: 'skipped', result: {reason: !handler ? 'actionUnavailable' : running.has(data.actionId) ? 'busy' : 'expired'}};
        } else {
          running.add(data.actionId);
          try { completion = {status: 'succeeded', result: (await handler(data.params)) ?? null}; }
          catch (error) { completion = {status: 'failed', error: {code: 'WEB_ACTION_FAILED', message: String(error)}}; }
          finally { running.delete(data.actionId); }
        }
        try { await client.call('shortcut.complete', {invocationId: data.invocationId,
          documentGeneration: data.documentGeneration, ...completion}); }
        catch (error) { onStatus({key: 'shortcut.confirmationFailed', error}); }
      });
      async function connect() {
        const ready = await client.call('shortcut.ready', {actionIds: [...handlers.keys()]});
        if (disposed) return;
        generation = ready.documentGeneration;
        await client.call('shortcut.activate', {documentGeneration: generation});
        return client.call('shortcut.list', null);
      }
      try {
        await client.ready();
        // The native session becomes available at load completion.
        for (let attempt = 0; ; attempt++) {
          try { await connect(); break; }
          catch (error) {
            if (error.code !== 'WEB_NOT_READY' || attempt >= 19) throw error;
            await new Promise(resolve => setTimeout(resolve, 100));
          }
        }
      } catch (error) { off(); throw error; }
      return {
        list: () => client.call('shortcut.list', null),
        check: async binding => { const {revision} = await client.call('shortcut.list', null);
          return client.call('shortcut.check', {binding, expectedRevision: revision}); },
        async save(binding) {
          const state = await client.call('shortcut.list', null);
          return client.call(state.bindings.some(item => item.id === binding.id) ? 'shortcut.update' : 'shortcut.bind',
            {binding, expectedRevision: state.revision, operationId: crypto.randomUUID()});
        },
        async setEnabled(id, enabled) {
          const {revision} = await client.call('shortcut.list', null);
          return client.call('shortcut.setEnabled', {id, enabled, expectedRevision: revision, operationId: crypto.randomUUID()});
        },
        async unbind(id) {
          const {revision} = await client.call('shortcut.list', null);
          return client.call('shortcut.unbind', {id, expectedRevision: revision, operationId: crypto.randomUUID()});
        },
        retry: id => client.call('shortcut.retry', {id}),
        async dispose() {
          disposed = true; generation = null; off();
          // Component teardown revokes the action list; it never deletes bindings.
          try { await client.call('shortcut.ready', {actionIds: []}); }
          catch (error) { onStatus({key: 'shortcut.disconnected', error}); }
        },
      };
    },
  };
})();
