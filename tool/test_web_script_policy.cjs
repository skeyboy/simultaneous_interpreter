const assert=require('node:assert/strict');
const {resolveScript,listScripts,runtimeCommand}=require('./web_script_policy.cjs');
const config={npmScripts:{build:{viteMode:'production'},'build:test':{viteMode:'development'}}};
const pkg={scripts:{build:'vite build --mode production','build:test':'vite build --mode development',dev:'vite','build:hash':'VITE_ROUTER_TYPE=hash vite build'}};
assert.deepEqual(listScripts(config,pkg).map(s=>s.name),['build','build:test']);
assert.notEqual(resolveScript(config,pkg,'build').sha256,resolveScript(config,pkg,'build:test').sha256);
assert.throws(()=>resolveScript(config,pkg,'build & whoami'),/Invalid/);
assert.throws(()=>resolveScript(config,pkg,'dev'),/Unsupported/);
assert.throws(()=>resolveScript(config,{scripts:{build:'vite build --mode gray'}},'build'),/reviewed/);
assert.throws(()=>resolveScript(config,{scripts:{...pkg.scripts,postbuild:'node upload.js'}},'build'),/hook/);
assert.throws(()=>resolveScript(config,{scripts:{}},'build'),/reviewed/);
const realConfig=require('../config/web-build.json');
const hashNames=Object.keys(realConfig.npmScripts).filter(name=>name.endsWith(':hash'));
assert.equal(hashNames.length,7);
for(const name of hashNames){
  const mode=realConfig.npmScripts[name].viteMode;
  const command=`VITE_ROUTER_TYPE=hash ${name==='build:test:hash'?'VITE_SHOW_CONSOLE=true ':''}vite build --mode ${mode} && node scripts/zip-dist.js`;
  const script=resolveScript(realConfig,{scripts:{[name]:command}},name);
  assert.equal(script.routerType,'hash');
  assert.equal(runtimeCommand(script),`vite build --mode ${mode} && node scripts/zip-dist.js`);
  assert.equal(script.showConsole,name==='build:test:hash');
  assert.deepEqual(listScripts(realConfig,{scripts:{[name]:command}}).map(s=>s.name),[name]);
  for(const bad of [command+' && whoami',command.replace('zip-dist.js','upload.js'),command.replace('=hash','=history')]){
    assert.throws(()=>resolveScript(realConfig,{scripts:{[name]:bad}},name),/reviewed/);
  }
  assert.throws(()=>resolveScript(realConfig,{scripts:{[name]:command,[`post${name}`]:'node upload.js'}},name),/hook/);
}
console.log('npm script policy: environment isolation, command injection, hooks and missing/changed scripts passed');
