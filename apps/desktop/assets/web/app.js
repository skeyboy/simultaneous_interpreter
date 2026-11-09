const output = document.querySelector('#output');
const show = value => { output.textContent = JSON.stringify(value, null, 2); };
async function invoke(method, params) { try { show(await interpreter.call(method, params)); } catch (error) { show({error: error.message}); } }
document.querySelector('#info').onclick = () => invoke('app.info');
document.querySelector('#ping').onclick = () => invoke('system.ping', {message:'Hello Flutter'});
interpreter.onEvent(show);
interpreter.ready().then(async () => show({status:'ready',context:await interpreter.call('window.getContext')})).catch(error => show({error:error.message}));

interpreter.register('web.echo', params => { show({fromFlutter:params}); return params; });
interpreter.register('web.empty', () => null);
document.querySelector('#complex').onclick = () => invoke('system.ping', {session:{text:'中文往返',segments:[{start:0,text:'你好'},null],active:true}});
document.querySelector('#empty').onclick = () => invoke('system.ping');
document.querySelector('#array').onclick = () => invoke('system.ping', [1,'中文',null,{nested:[false]}]);

document.querySelector('#new-window').onclick = () => invoke('window.open');
document.querySelector('#pin-window').onclick = () => invoke('window.setAlwaysOnTop', {enabled:true});
document.querySelector('#unpin-window').onclick = () => invoke('window.setAlwaysOnTop', {enabled:false});
document.querySelector('#window-state').onclick = () => invoke('window.getState');
document.querySelector('#window-test').onclick = () => windowSmokeTest().catch(error => show({error:error.message}));


document.querySelector('#custom-window').onclick = () => invoke('window.open', {
  title:'译员同传 · 参数窗口', width:900, height:640, x:120, y:100, alwaysOnTop:true,
  data:{sessionId:'demo-001',segments:[{text:'来自父窗口的中文参数'},null],settings:{language:'zh-CN'}}
});
document.querySelector('#window-context').onclick = () => invoke('window.getContext');

document.querySelector('#open-logs').onclick = () => invoke('window.openLogs');
document.querySelector('#write-log').onclick = () => invoke('log.write', {level:'info',message:'来自 JS 的日志',data:{session:'demo',items:[1,null,{text:'中文'}]}});

const endpointEvents = {interpreterBridge:0,logBridge:0,windowBridge:0,echoBridge:0};
for (const name of Object.keys(endpointEvents)) {
  const endpoint = interpreter.createClient(name);
  if (name !== 'interpreterBridge') endpoint.register('web.echo', params => ({handlerName:name,data:params}));
  endpoint.onEvent(() => { endpointEvents[name]++; });
}
async function multiHandlerDemo() {
  const log = interpreter.createClient('logBridge');
  const windows = interpreter.createClient('windowBridge');
  const echo = interpreter.createClient('echoBridge');
  await log.call('log.write',{message:'独立 logBridge 日志',data:{items:[null,'中文']}});
  const state = await windows.call('window.getState');
  const payload = {nested:[null,{text:'中文'}]};
  const response = await echo.invoke(payload);
  let isolated = false;
  try { await log.call('window.getState'); } catch(error) { isolated = error.message.includes('METHOD_NOT_FOUND'); }
  const passed = isolated && JSON.stringify(payload) === JSON.stringify(response) && typeof state.id === 'number';
  const report = {passed,isolated,state,response};
  show(report);
  return report;
}
interpreter.register('web.multiHandlerDemo',multiHandlerDemo);
interpreter.register('web.resetEndpointEvents',() => { for(const name of Object.keys(endpointEvents)) endpointEvents[name] = 0; return null; });
interpreter.register('web.endpointEvents',() => ({...endpointEvents}));
interpreter.register('web.runtimeHandlerDemo',params => interpreter.createClient(params.handlerName).invoke(params.payload));
document.querySelector('#multi-handler').onclick = () => multiHandlerDemo().catch(error => show({error:error.message}));
document.querySelector('#runtime-handler').onclick = async () => {
  try { show(await interpreter.createClient('runtimeBridge').invoke({text:'动态注册',list:[null,1]})); }
  catch(error) { show({error:'请先点击 Flutter 工具栏的注册扩展按钮',detail:error.message}); }
};
