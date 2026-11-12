// Uses only JS → Flutter calls. A new window reads its own context in app.js.
async function windowSmokeTest() {
  const windows = interpreter.createClient('windowBridge');
  const initial = await windows.call('window.getState');
  let pinned;
  let unpinned;
  try {
    pinned = await windows.call('window.setAlwaysOnTop', {enabled: true});
    unpinned = await windows.call('window.setAlwaysOnTop', {enabled: false});
  } finally {
    await windows.call('window.setAlwaysOnTop', {enabled: initial.alwaysOnTop});
  }
  const restored = await windows.call('window.getState');
  const options = {
    title: webI18n.t('testWindow'), width: 900, height: 640, x: 120, y: 100,
    alwaysOnTop: true,
    data: {sessionId: 'smoke', items: [null, {text: '中文参数'}]}
  };
  const child = await windows.call('window.open', options);
  const checks = {
    pinned: pinned.id === initial.id && pinned.alwaysOnTop === true,
    unpinned: unpinned.id === initial.id && unpinned.alwaysOnTop === false,
    restored: restored.alwaysOnTop === initial.alwaysOnTop,
    child: typeof child.id === 'number' && child.id !== initial.id && child.isMain === false,
    options: child.title === options.title && child.width === options.width &&
      child.height === options.height && child.x === options.x && child.y === options.y &&
      child.alwaysOnTop === options.alwaysOnTop
  };
  const report = {passed: Object.values(checks).every(Boolean), checks, child};
  show(report);
  return report;
}
