const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync('apps/desktop/assets/web/app_update_demo.js','utf8');
async function main() {
  const elements = new Map();
  const element = id => {
    if (!elements.has(id)) elements.set(id,{hidden:true,value:'',disabled:false,listeners:{},addEventListener(name,listener){this.listeners[name]=listener;}});
    return elements.get(id);
  };
  element('app-update-url').value='https://cdn.pnutsai.com/download/app/interpreter-pnuts.exe';
  element('app-update-version').value='2.3.2';
  const calls=[];
  let receive;
  let failDownload=false;
  const window={__INTERPRETER_DEBUG__:true,addEventListener(name,listener){receive=listener;},
    interpreter:{ready:async()=>{},createClient:()=>({call:async key=>calls.push({key})})},
    flutter_inappwebview:{callHandler:async(name,data)=>{
      calls.push({name,data});
      if(name==='getFlutterVersion')return {version:'0.1.0',platform:'windows'};
      if(data.action==='subscribe'||data.action==='getState')return {task:null};
      if(failDownload)throw Error('NETWORK_ERROR');
      return {taskId:'task',state:'queued',revision:1,progress:0};
    }}};
  vm.runInNewContext(source,{window,document:{getElementById:element},crypto:{randomUUID:()=> 'manual-click'},console:{info(){},error(){}},Set,JSON,Number,String});
  await new Promise(resolve=>setImmediate(resolve));
  assert.equal(element('app-update-demo').hidden,false);
  assert.ok(!calls.some(call=>call.data?.url),'Loading the asset must not download an installer');
  await element('app-update-download').listeners.click();
  const request=calls.find(call=>call.data?.url).data;
  assert.equal(request.key,'2.3.2');assert.equal(request.url,element('app-update-url').value);
  receive({detail:{key:'appUpdateStatus',data:{taskId:'task',revision:2,state:'preparingInstall',progress:100}}});
  assert.equal(element('app-update-download').disabled,true);
  assert.ok(!calls.some(call=>call.data?.action==='install'),'The page never confirms installation');
  receive({detail:{key:'appUpdateStatus',data:{taskId:'task',revision:3,state:'failed',progress:100,error:{code:'HELPER_EXITED',message:'exit 2'}}}});
  assert.equal(element('app-update-download').disabled,false);
  assert.match(element('app-update-state').textContent,/HELPER_EXITED/);
  failDownload=true;await element('app-update-download').listeners.click();
  assert.match(element('app-update-state').textContent,/NETWORK_ERROR/);
  assert.equal(element('app-update-download').disabled,false);
  console.log('Asset update demo: explicit user download, percent/status display, no JS install, and failed-request retry passed.');
}
main().catch(error=>{console.error(error);process.exitCode=1;});
