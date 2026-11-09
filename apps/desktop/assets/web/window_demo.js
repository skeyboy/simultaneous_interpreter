interpreter.register('web.lifecycleRequest', async () => {
  const context = await interpreter.call('window.getContext');
  if (!context.data?.lifecycleToken) return null;
  return interpreter.createClient('runtimeBridge').invoke({token:context.data.lifecycleToken});
});
async function windowSmokeTest() {
  const before = await interpreter.call('window.getState');
  let child, pinned, unpinned;
  try {
    pinned = await interpreter.call('window.setAlwaysOnTop', {enabled:true});
    unpinned = await interpreter.call('window.setAlwaysOnTop', {enabled:false});
    child = await interpreter.call('window.open', {title:'参数验收窗口', width:900, height:640, x:120, y:100, alwaysOnTop:true, data:{sessionId:'smoke',items:[null,{text:'中文参数'}]}});
    if (child.id === before.id || child.isMain || child.title !== '参数验收窗口' || child.width !== 900 || child.height !== 640 || !child.alwaysOnTop || !pinned.alwaysOnTop || unpinned.alwaysOnTop) {
      throw Error('Native window verification failed: '+JSON.stringify({before,child,pinned,unpinned}));
    }
    const report = {passed:true, before, child, pinned, unpinned};
    show(report);
    return report;
  } finally {
    await interpreter.call('window.setAlwaysOnTop', {enabled:before.alwaysOnTop});
  }
}
interpreter.register('web.windowSmokeTest', () => windowSmokeTest().catch(error => ({passed:false,error:error.message})));

interpreter.register('web.windowStateTest', async () => {
  const before = await interpreter.call('window.getState');
  const context = await interpreter.call('window.getContext');
  const dataValid = context.data?.sessionId === 'smoke' && context.data.items[1].text === '中文参数';
  try {
    const pinned = await interpreter.call('window.setAlwaysOnTop', {enabled:true});
    const unpinned = await interpreter.call('window.setAlwaysOnTop', {enabled:false});
    return {passed:dataValid && pinned.alwaysOnTop && !unpinned.alwaysOnTop && pinned.id === before.id, context, before, pinned, unpinned};
  } finally {
    await interpreter.call('window.setAlwaysOnTop', {enabled:before.alwaysOnTop});
  }
});
