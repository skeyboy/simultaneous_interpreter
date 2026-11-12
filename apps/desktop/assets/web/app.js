const output = document.querySelector('#output');
const show = value => { delete output.dataset.i18n; output.textContent = JSON.stringify(value, null, 2); };
const showError = error => show({error: {code: error.code ?? null, message: error.message}});
async function invoke(key, data) { try { show(await interpreter.call(key, data)); } catch (error) { showError(error); } }
document.querySelector('#info').onclick = () => invoke('app.info');
document.querySelector('#ping').onclick = () => invoke('system.ping', {message:'Hello Flutter'});
// All native messages share receiveFlutter; route business messages by key.
let unsubscribeMessages;
function listenToFlutter() {
  if (unsubscribeMessages) return;
  unsubscribeMessages = interpreter.onMessage(({key, data}) => {
    if (key === 'locale.changed') return;
    const messageOutput = document.querySelector('#message-output');
    delete messageOutput.dataset.i18n;
    messageOutput.textContent = JSON.stringify({key, data}, null, 2);
    if (key === 'native.counter') document.querySelector('#counter').textContent = String(data.count);
  });
  document.querySelector('#listen').disabled = true;
  document.querySelector('#unlisten').disabled = false;
  webI18n.setText(document.querySelector('#listener-status'), 'listening');
}
document.querySelector('#listen').onclick = listenToFlutter;
document.querySelector('#unlisten').onclick = () => {
  unsubscribeMessages?.();
  unsubscribeMessages = null;
  document.querySelector('#listen').disabled = false;
  document.querySelector('#unlisten').disabled = true;
  webI18n.setText(document.querySelector('#listener-status'), 'notListening');
};
listenToFlutter();

document.querySelector('#complex').onclick = () => invoke('system.ping', {session:{text:'中文往返',segments:[{start:0,text:'你好'},null],active:true}});
document.querySelector('#empty').onclick = () => invoke('system.ping');
document.querySelector('#null').onclick = () => invoke('system.ping', null);

// The native Promise returns the envelope; SDK call() unwraps result or throws.
document.querySelector('#raw-call').onclick = async () => {
  try {
    await interpreter.ready();
    show(await window.flutter_inappwebview.callHandler(
      'windowBridge', {key: 'window.getState', data: {}}
    ));
  } catch (error) { showError(error); }
};
document.querySelector('#raw-error').onclick = async () => {
  try {
    await interpreter.ready();
    show(await window.flutter_inappwebview.callHandler(
      'windowBridge', {key: 'window.setAlwaysOnTop', data: {enabled: 'true'}}
    ));
  } catch (error) { showError(error); }
};
document.querySelector('#sdk-error').onclick = () => invoke('demo.missing');
document.querySelector('#array').onclick = () => invoke('system.ping', [1,webI18n.t('chinese'),null,{nested:[false]}]);

document.querySelector('#new-window').onclick = () => invoke('window.open');
async function invokeWindowHandler(handler, argument) {
  try {
    await interpreter.ready();
    show(await window.flutter_inappwebview.callHandler(handler, argument));
  } catch (error) { showError(error); }
}
document.querySelector('#pin-window').onclick = () => invokeWindowHandler('interpreterSetPinned', true);
document.querySelector('#unpin-window').onclick = () => invokeWindowHandler('interpreterSetPinned', false);
document.querySelector('#restore-normal').onclick = () => invokeWindowHandler('interpreterSetWindowSize', {mode: 'normal'});
document.querySelector('#lang-zh').onclick = () => invokeWindowHandler('changeLang', ['zh-CN']);
document.querySelector('#lang-en').onclick = () => invokeWindowHandler('changeLang', ['en']);
document.querySelector('#lang-system').onclick = () => invokeWindowHandler('changeLang', ['system']);

const windowSizeForm = document.querySelector('#window-size-form');
const windowWidth = document.querySelector('#window-width');
const windowHeight = document.querySelector('#window-height');
const windowMode = document.querySelector('#window-mode');
windowMode.onchange = () => {
  windowWidth.min = windowMode.value === 'normal' ? '320' : '160';
  windowHeight.min = '120';
};
windowSizeForm.onsubmit = event => {
  event.preventDefault();
  if (!windowSizeForm.reportValidity()) return;
  const options = {};
  if (windowWidth.value !== '') options.width = Number(windowWidth.value);
  if (windowHeight.value !== '') options.height = Number(windowHeight.value);
  for (const axis of ['x', 'y']) {
    const value = document.querySelector(`#window-${axis}`).value;
    if (value !== '') options[axis] = Number(value);
  }
  if (windowMode.value !== '') options.mode = windowMode.value;
  const resizable = document.querySelector('#window-resizable').value;
  if (resizable !== '') options.resizable = resizable === 'true';
  return invokeWindowHandler('interpreterSetWindowSize', options);
};
document.querySelector('#window-state').onclick = () => invoke('window.getState');
document.querySelector('#window-test').onclick = () => windowSmokeTest().catch(error => show({error:error.message}));


document.querySelector('#custom-window').onclick = () => invoke('window.open', {
  title:webI18n.t('parameterWindow'), width:900, height:640, x:120, y:100, alwaysOnTop:true,
  data:{sessionId:'demo-001',segments:[{text:'来自父窗口的中文参数'},null],settings:{language:'zh-CN'}}
});
document.querySelector('#window-context').onclick = () => invoke('window.getContext');

document.querySelector('#open-logs').onclick = () => invoke('window.openLogs');
document.querySelector('#write-log').onclick = () => invoke('log.write', {level:'info',message:'来自 JS 的日志',data:{session:'demo',items:[1,null,{text:'中文'}]}});

async function multiHandlerDemo() {
  const log = interpreter.createClient('logBridge');
  const windows = interpreter.createClient('windowBridge');
  const echo = interpreter.createClient('echoBridge');
  await log.call('log.write',{message:'独立 logBridge 日志',data:{items:[null,'中文']}});
  const state = await windows.call('window.getState');
  const payload = {nested:[null,{text:'中文'}]};
  const response = await echo.invoke(payload);
  let isolated = false;
  try { await log.call('window.getState'); } catch(error) { isolated = error.code === 'METHOD_NOT_FOUND'; }
  const passed = isolated && JSON.stringify(payload) === JSON.stringify(response) && typeof state.id === 'number';
  const report = {passed,isolated,state,response};
  show(report);
  return report;
}
document.querySelector('#multi-handler').onclick = () => multiHandlerDemo().catch(error => show({error:error.message}));
document.querySelector('#runtime-handler').onclick = async () => {
  try { show(await interpreter.createClient('runtimeBridge').invoke({text:'动态注册',list:[null,1]})); }
  catch(error) { show({hint:webI18n.t('runtimeHint'),error:{code:error.code ?? null,message:error.message}}); }
};

// Integration checks use the same event and native handler paths as production.
interpreter.onMessage(async ({key}) => {
  if (key !== 'smoke.run') return;
  const report = async (kind, action) => {
    let result;
    try { result = await action(); }
    catch (error) { result = {passed:false,error:error.message}; }
    await interpreter.createClient('smokeBridge').invoke({kind,report:result});
  };
  await report('handlers', multiHandlerDemo);
  await report('windows', async () => {
    const state = await interpreter.call('window.getState');
    if (state.isMain) return windowSmokeTest();
    const context = await interpreter.call('window.getContext');
    return {passed:context.data?.sessionId === 'smoke' && context.data.items[1].text === '中文参数',context};
  });
});
interpreter.ready().then(async () => {
  webI18n.setText(document.querySelector('#bridge-status'), 'bridgeReady');
  const context = await interpreter.call('window.getContext');
  show({status:'ready',context});
  if (context.data?.lifecycleToken) {
    await interpreter.createClient('runtimeBridge').invoke({token:context.data.lifecycleToken});
  }
}).catch(error => {
  webI18n.setText(document.querySelector('#bridge-status'), 'bridgeUnavailable');
  showError(error);
});
