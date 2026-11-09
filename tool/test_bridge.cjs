const fs = require('node:fs');
const vm = require('node:vm');
const assert = require('node:assert/strict');
const listeners = new Map();
const replies = [];
const window = {
  addEventListener: (name, fn) => { if(!listeners.has(name)) listeners.set(name,new Set()); listeners.get(name).add(fn); },
  removeEventListener: (name,fn) => { const group=listeners.get(name); if(group) {group.delete(fn);if(!group.size)listeners.delete(name);} },
  flutter_inappwebview: {callHandler: async (handlerName, message) => {
    if (message.type === 'response') { replies.push({...message,transport:handlerName}); return null; }
    return {version:1,handlerName,id:message.id,ok:true,result:message.params};
  }}
};
vm.runInNewContext(fs.readFileSync('apps/desktop/assets/web/bridge.js','utf8'), {window,setTimeout,clearTimeout});
(async () => {
  const sdk = window.interpreter;
  for (const value of [null,[],{},'',false,0,{nested:['中文',null]}]) {
    assert.equal(JSON.stringify(await sdk.call('echo',value)),JSON.stringify(value));
  }
  assert.equal(await sdk.call('echo'),null);
  for (const method of ['', '  ', null, 42]) {
    await assert.rejects(sdk.call(method), /Expected method name/);
  }
  const sameCallback = () => 'replacement';
  const removeOld = sdk.register('replace', sameCallback);
  assert.equal(removeOld(), true);
  const removeNew = sdk.register('replace', sameCallback);
  assert.equal(removeOld(), false);
  await sdk.receive({version:1,type:'request',id:'replace',method:'replace'});
  assert.equal(replies.pop().result, 'replacement');
  removeNew();
  const originalTransport = window.flutter_inappwebview.callHandler;
  window.flutter_inappwebview.callHandler = async (_, message) => ({
    version:1, id:message.id, ok:false,
    error:{code:'REVISION_CONFLICT', message:'Reload configuration'}
  });
  await assert.rejects(sdk.call('update'), error => error.code === 'REVISION_CONFLICT');
  window.flutter_inappwebview.callHandler = async (_, message) => ({version:1,id:message.id,ok:false});
  await assert.rejects(sdk.call('update'), /Invalid response/);
  window.flutter_inappwebview.callHandler = originalTransport;
  sdk.register('web.echo', p => p);
  sdk.register('web.empty', () => {});
  sdk.register('web.fail', () => { throw Error('private'); });
  for (const method of ['web.echo','web.empty','missing','web.fail']) {
    await sdk.receive({version:1,type:'request',id:method,method,params:{list:[null,'中文']}});
  }
  assert.equal(replies[0].ok,true);
  assert.equal(replies[1].result,null);
  assert.equal(replies[2].error.code,'METHOD_NOT_FOUND');
  assert.equal(replies[3].ok,false);
  assert.ok(!JSON.stringify(replies[3]).includes('private'));
  let event;
  const off = sdk.onEvent(value => event = value);
  for(const listener of listeners.get('interpreter:event')) listener({detail:{version:1,event:'empty',payload:null}});
  assert.equal(event.payload,null);
  off();
  assert.ok(!listeners.has('interpreter:event'));
  const log = sdk.createClient('logBridge');
  const windows = sdk.createClient('windowBridge');
  assert.equal(sdk.createClient('logBridge'),log);
  assert.throws(() => sdk.createClient(null));
  assert.throws(() => sdk.createClient('bad name'));
  log.register('same',() => 'log'); windows.register('same',() => 'window');
  await window.interpreterBridge.receive('logBridge',{version:1,type:'request',handlerName:'logBridge',id:'l',method:'same'});
  await window.interpreterBridge.receive('windowBridge',{version:1,type:'request',handlerName:'windowBridge',id:'w',method:'same'});
  assert.equal(replies.at(-2).result,'log'); assert.equal(replies.at(-2).transport,'logBridge');
  assert.equal(replies.at(-1).result,'window'); assert.equal(replies.at(-1).transport,'windowBridge');
  assert.equal(await log.invoke(null),null);
  let defaultEvents=0, logEvents=0, windowEvents=0;
  const offDefault=sdk.onEvent(() => defaultEvents++);
  const offLog=log.onEvent(() => logEvents++);
  const offWindow=windows.onEvent(() => windowEvents++);
  for(const listener of listeners.get('interpreter:event')) listener({detail:{version:1,handlerName:'logBridge',event:'x',payload:null}});
  assert.deepEqual([defaultEvents,logEvents,windowEvents],[0,1,0]);
  offDefault();offLog();offWindow();
  console.log('JS bridge scenarios passed (named handlers, responses and events isolated)');
})().catch(e => {console.error(e);process.exitCode=1;});
