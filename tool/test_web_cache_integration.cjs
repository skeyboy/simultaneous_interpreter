// Exercise the real Git/npm/cache pipeline with a tiny local build tool. No
// registry/network access or production checkout changes are needed.
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {spawnSync}=require('node:child_process');
const fixtureDirectory=fs.mkdtempSync(path.join(os.tmpdir(),'si-web-cache-integration-'));
let fixture=fixtureDirectory;
// Hosted Windows runners expose TEMP through an 8.3 alias. Exercise that path
// locally too when the volume provides short names.
if(process.platform==='win32'){
  const short=spawnSync('cmd.exe',['/d','/c','for %I in ("%SI_WEB_CACHE_FIXTURE%") do @echo %~sI'],
    {cwd:os.tmpdir(),windowsVerbatimArguments:true,env:{...process.env,SI_WEB_CACHE_FIXTURE:fixtureDirectory},encoding:'utf8'});
  if(short.status!==0)throw Error('Could not resolve Windows fixture path');
  fixture=short.stdout.trim();
}
function run(command,args,cwd,env=process.env){
  const result=spawnSync(command,args,{cwd,env,encoding:'utf8',shell:process.platform==='win32' && command==='npm.cmd'});
  if(result.status!==0)throw Error(`${command} failed: ${result.stdout}\n${result.stderr}`);
  return result.stdout.trim();
}
function write(file,contents){fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,contents);}
try{
  const host=path.join(fixture,'host'),source=path.join(fixture,'web'),cache=path.join(fixture,'cache');
  const npm=process.platform==='win32'?'npm.cmd':'npm';
  const npmVersion=run(npm,['--version'],fixture);
  for(const file of ['web_assets.cjs','web_zip.cjs','web_build_cache.cjs','web_script_policy.cjs','network_retry.cjs'])write(path.join(host,'tool',file),fs.readFileSync(path.join(__dirname,file)));
  write(path.join(host,'config/web-build.json'),JSON.stringify({nodeMajor:Number(process.versions.node.split('.')[0]),npmMajor:Number(npmVersion.split('.')[0]),rules:[],npmScripts:{build:{viteMode:'production'},'build:test':{viteMode:'development'},'build:hash':{viteMode:'production',routerType:'hash'}}}));
  write(path.join(host,'build-source-context.json'),JSON.stringify({appBranch:'main',appCommit:'a'.repeat(40),webRepository:source}));
  write(path.join(source,'package.json'),JSON.stringify({name:'cache-fixture',version:'1.0.0',scripts:{build:'vite build --mode production','build:test':'vite build --mode development','build:hash':'VITE_ROUTER_TYPE=hash vite build --mode production && node scripts/zip-dist.js'},dependencies:{vite:'file:vendor/vite'}}));
  write(path.join(source,'scripts/zip-dist.js'),`const fs=require('fs'),assert=require('assert');assert.equal(process.env.VITE_ROUTER_TYPE,'hash');fs.writeFileSync('dist/hash-post-build.txt','executed');fs.writeFileSync('scripts/zip/dist.zip','fixture');`);
  write(path.join(source,'vendor/vite/package.json'),JSON.stringify({name:'vite',version:'1.0.0',bin:{vite:'bin/vite.js'}}));
  write(path.join(source,'vendor/vite/bin/vite.js'),`#!/usr/bin/env node\nconst fs=require('fs'),path=require('path');const index=process.argv.indexOf('--outDir');const out=index<0?'dist':process.argv[index+1];fs.mkdirSync(out,{recursive:true});fs.writeFileSync(path.join(out,'index.html'),fs.readFileSync('src/input.txt'));`);
  write(path.join(source,'src/input.txt'),'first-source');
  run(npm,['install','--package-lock-only','--ignore-scripts','--no-audit','--no-fund'],source);
  function git(...args){return run('git',['-c','safe.directory=*','-C',source,...args],fixture);}
  git('init');git('config','user.name','Cache fixture');git('config','user.email','fixture@example.invalid');
  git('remote','add','origin','https://example.invalid/web.git');git('add','.');git('commit','-qm','first');
  let commit=git('rev-parse','HEAD');
  function build(name,trace,buildCache=cache,npmScript=''){
    const artifact=path.join(host,'build',name),timings=path.join(host,'build',name+'.json');
    fs.mkdirSync(path.dirname(artifact),{recursive:true});
    const output=run(process.execPath,[path.join(host,'tool/web_assets.cjs'),'build','--mode','release','--commit',commit,'--vite-mode','production',
      '--offline','true','--cache-directory',buildCache,'--artifact',artifact,'--timings',timings,...(npmScript?['--npm-script',npmScript]:[])],host,{...process.env,CODEX_TOOL_CALL_ID:trace});
    return {output,artifact,timing:JSON.parse(fs.readFileSync(timings))};
  }
  const cold=build('cold','first-terminal');assert.equal(cold.timing.cacheHit,false);
  const warm=build('warm','second-terminal');assert.equal(warm.timing.cacheHit,false);
  const scripted=build('scripted','script-terminal',cache,'build');
  assert.equal(scripted.timing.cacheHit,false);
  assert(scripted.timing.timings.some(item=>item.name==='npm-script'));
  assert.equal(JSON.parse(fs.readFileSync(path.join(scripted.artifact,'web-build.json'))).npmScript.name,'build');
  assert.notEqual(scripted.timing.cacheKey,cold.timing.cacheKey);
  assert.equal(build('scripted-warm','another-terminal',cache,'build').timing.cacheHit,false);
  const hashBuild=build('hash-router','hash-terminal',cache,'build:hash');
  const hashManifest=JSON.parse(fs.readFileSync(path.join(hashBuild.artifact,'web-build.json')));
  assert.equal(hashManifest.entryPath,'/#/interpreter');assert.equal(hashManifest.routerType,'hash');
  assert.equal(hashManifest.runtimeProfile,'interpreter-production-hash');
  assert.equal(fs.readFileSync(path.join(hashBuild.artifact,'hash-post-build.txt'),'utf8'),'executed');
  assert.equal(JSON.parse(fs.readFileSync(path.join(source,'package.json'))).scripts['build:hash'],'VITE_ROUTER_TYPE=hash vite build --mode production && node scripts/zip-dist.js');
  assert.throws(()=>build('wrong-environment','trace',cache,'build:test'),/disagree/);
  assert.equal(fs.readFileSync(path.join(warm.artifact,'index.html'),'utf8'),'first-source');
  write(path.join(cache,'artifacts',cold.timing.cacheKey,'index.html'),'stale cached output');
  const repaired=build('repaired','third-terminal');assert.equal(repaired.timing.cacheHit,false);
  assert(!fs.existsSync(path.join(cache,'artifacts',cold.timing.cacheKey)));assert(repaired.timing.timings.some(item=>item.name==='npm-ci'));
  write(path.join(source,'src/input.txt'),'changed-source');git('add','.');git('commit','-qm','source-only');commit=git('rev-parse','HEAD');
  const changed=build('changed','fourth-terminal');assert.equal(changed.timing.cacheHit,false);
  assert.equal(fs.readFileSync(path.join(changed.artifact,'index.html'),'utf8'),'changed-source');
  write(path.join(source,'vendor/vite/package.json'),JSON.stringify({name:'vite',version:'1.0.1',bin:{vite:'bin/vite.js'}}));
  run(npm,['install','--package-lock-only','--ignore-scripts','--no-audit','--no-fund'],source);git('add','.');git('commit','-qm','dependency-change');commit=git('rev-parse','HEAD');
  const dependency=build('dependency','fifth-terminal');assert(dependency.timing.timings.some(item=>item.name==='npm-ci'));
  // Like actions/checkout: a shallow checkout stays pinned while a later fetch
  // supplies a new commit which is not reachable from its local HEAD/branches.
  const shallow=path.join(fixture,'shallow'),shallowCache=path.join(fixture,'shallow-cache');
  run('git',['clone','--no-local','--depth','1',source,shallow],fixture);
  run('git',['-C',shallow,'checkout','--detach','HEAD'],fixture);
  run('git',['-C',shallow,'remote','set-url','origin','https://example.invalid/web.git'],fixture);
  write(path.join(host,'build-source-context.json'),JSON.stringify({appBranch:'main',appCommit:'a'.repeat(40),webRepository:shallow}));
  for(const [index,contents] of ['shallow-cold','shallow-reused'].entries()){
    write(path.join(source,'src/input.txt'),contents);git('add','.');git('commit','-qm',contents);commit=git('rev-parse','HEAD');
    run('git',['-C',shallow,'fetch','--no-tags',source,commit],fixture);
    const result=build(contents,`shallow-${index}`,shallowCache);
    assert.equal(fs.readFileSync(path.join(result.artifact,'index.html'),'utf8'),contents);
    assert.equal(result.timing.cacheHit,false);
  }
  // A Jenkins workspace may be removed while its Web sandbox remains cached.
  const persistent=path.join(fixture,'persistent.git'),ephemeral=path.join(fixture,'ephemeral'),durableCache=path.join(fixture,'durable-cache');
  run('git',['clone','--bare',source,persistent],fixture);
  run('git',['-C',persistent,'remote','set-url','origin','https://example.invalid/web.git'],fixture);
  function recreateEphemeral(){
    run('git',['clone',source,ephemeral],fixture);
    run('git',['-C',ephemeral,'remote','set-url','origin','https://example.invalid/web.git'],fixture);
    write(path.join(host,'build-source-context.json'),JSON.stringify({appBranch:'main',appCommit:'a'.repeat(40),webRepository:ephemeral,webObjectRepository:persistent}));
  }
  recreateEphemeral();const durable=build('durable','first-job',durableCache);
  if(!path.resolve(ephemeral).startsWith(path.resolve(fixture)+path.sep))throw Error('Unsafe ephemeral fixture path');
  fs.rmSync(ephemeral,{recursive:true,force:true});recreateEphemeral();
  write(path.join(durableCache,'artifacts',durable.timing.cacheKey,'index.html'),'stale cached output');
  const rebuilt=build('durable-rebuilt','next-job',durableCache);
  assert.equal(rebuilt.timing.cacheHit,false);assert(rebuilt.timing.timings.some(item=>item.name==='npm-ci'));
  assert.equal(fs.readFileSync(path.join(rebuilt.artifact,'index.html'),'utf8'),'shallow-reused');
  console.log('Web cache integration passed: npm scripts, cache corruption, dependency isolation, shallow commits and durable CI Git references');
}finally{
  if(!path.resolve(fixtureDirectory).startsWith(path.resolve(os.tmpdir())+path.sep))throw Error('Unsafe fixture cleanup');
  fs.rmSync(fixtureDirectory,{recursive:true,force:true});
}
