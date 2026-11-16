const assert=require('node:assert/strict');
const fs=require('node:fs');
const vm=require('node:vm');
const dart=fs.readFileSync('modules/webview/lib/src/web_context_menu.dart','utf8');
const script=dart.match(/const suppressPageContextMenuScript = r'''([\s\S]*?)''';/)[1];
for(const debug of [true,false]){
  let listener;const calls=[];
  const window={__INTERPRETER_DEBUG__:debug,addEventListener(name,callback,capture){assert.equal(name,'contextmenu');assert.equal(capture,true);listener=callback;},
    flutter_inappwebview:{callHandler(name,args){calls.push({name,args});return Promise.resolve(null);}}};
  vm.runInNewContext(script,{window});
  let prevented=false,stopped=false;
  listener({clientX:123,clientY:456,preventDefault(){prevented=true},stopImmediatePropagation(){stopped=true}});
  assert.ok(prevented&&stopped);
  assert.deepEqual(JSON.parse(JSON.stringify(calls)),debug ? [{name:'__interpreterContextMenu',args:{x:123,y:456}}] : []);
}
console.log('Web context menu: Debug forwarding, Release suppression and default-menu suppression passed.');
