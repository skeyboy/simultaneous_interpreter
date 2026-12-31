const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const {TextDecoder} = require('node:util');
const dart = fs.readFileSync('packages/app_update/lib/src/web_client.dart','utf8');
const source = dart.match(/r'''([\s\S]*?)'''/)[1];
async function main() {
  let receive;
  const calls = [];
  const info = {platform:'windows',version:'1.0.0',buildNumber:1,updateChannel:'stable',updateEnvironment:'production',capabilities:{autoInstallAfterDownload:true}};
  let response = {hasUpdate:true,download:{sha256:'a'.repeat(64),url:'https://cdn.example.com/setup.exe'},signedManifest:{
    payloadBase64:Buffer.from(JSON.stringify({version:'1.1.0'})).toString('base64')
  }};
  const task = {taskId:'task',revision:1,state:'queued',key:'1.1.0',progress:0};
  const bridge = {callHandler(name,...args) {
    calls.push({name,args});
    return Promise.resolve(name === 'getFlutterVersion' ? info : task);
  }};
  const window = {addEventListener(name,listener) { assert.equal(name,'receiveFlutter'); receive = listener; }};
  window.top = window;
  const context = {window,URL,Uint8Array,TextDecoder,location:{href:'https://web.example.com/interpreter'},
    atob:value=>Buffer.from(value,'base64').toString('binary'),
    fetch:async url=> {
      assert.equal(url.searchParams.get('updateEnvironment'),'production');
      assert.equal(url.searchParams.get('platform'),'windows');
      assert.equal(url.searchParams.get('channel'),'stable');
      return {ok:true,json:async()=>response};
    }};
  vm.runInNewContext(source, context);
  const client = window.interpreterAppUpdate;
  await assert.rejects(client.getState(), /BRIDGE_NOT_READY/);
  // Bridge can appear after document-start injection.
  window.flutter_inappwebview = bridge;
  const release = await client.check('/check');
  assert.equal((await client.version()).capabilities.autoInstallAfterDownload,true);
  assert.equal(release.version,'1.1.0');
  await client.download(release,'download-once');
  assert.equal(calls.at(-1).args[0].sha256, 'a'.repeat(64));
  assert.equal(calls.at(-1).args[0].key,'1.1.0');
  assert.equal(calls.at(-1).args[0].action,'download');
  const states = [];
  const unsubscribe = await client.subscribe(value => states.push(value));
  receive({detail:{key:'appUpdateStatus',data:{...task,revision:3,progress:42.5}}});
  receive({detail:{key:'appUpdateStatus',data:{...task,revision:2,progress:20}}});
  receive({detail:{key:'apkDownloadProgress',data:{progress:99}}});
  assert.equal(states.length,2); // Initial snapshot, followed by revision 3.
  assert.equal(states[1].progress,42.5);
  assert.ok(!calls.some(call=>call.args[0]?.action === 'install'));
  await client.install('task','1.1.0','install-once');
  assert.equal(calls.at(-1).args[0].operationId,'install-once');
  window.flutter_inappwebview = {callHandler(){return Promise.reject(new Error('Exception, APP_BUSY: finish the session'))}};
  await assert.rejects(client.install('task','1.1.0','retry'),error=>error.code === 'APP_BUSY');
  window.flutter_inappwebview = bridge;
  unsubscribe();
  await assert.rejects(client.check('http://untrusted.example.com/check'),/UNTRUSTED_CHECK_URL/);
  response = {code:4};
  await assert.rejects(client.check('/check'),/UPDATE_CHECK_FAILED/);
  console.log('App update Web client: version check, auto-install capability, download without confirmation, revisions and legacy retry passed.');
}
main().catch(error=>{console.error(error);process.exitCode=1});
