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
  for(const file of ['web_assets.cjs','web_build_cache.cjs'])write(path.join(host,'tool',file),fs.readFileSync(path.join(__dirname,file)));
  write(path.join(host,'config/web-build.json'),JSON.stringify({nodeMajor:Number(process.versions.node.split('.')[0]),npmMajor:Number(npmVersion.split('.')[0]),rules:[]}));
  write(path.join(host,'build-source-context.json'),JSON.stringify({appBranch:'main',appCommit:'a'.repeat(40),webRepository:source}));
  write(path.join(source,'package.json'),JSON.stringify({name:'cache-fixture',version:'1.0.0',dependencies:{vite:'file:vendor/vite'}}));
  write(path.join(source,'vendor/vite/package.json'),JSON.stringify({name:'vite',version:'1.0.0'}));
  write(path.join(source,'vendor/vite/bin/vite.js'),`const fs=require('fs'),path=require('path');const out=process.argv[process.argv.indexOf('--outDir')+1];fs.mkdirSync(out,{recursive:true});fs.writeFileSync(path.join(out,'index.html'),fs.readFileSync('src/input.txt'));`);
  write(path.join(source,'src/input.txt'),'first-source');
  run(npm,['install','--package-lock-only','--ignore-scripts','--no-audit','--no-fund'],source);
  function git(...args){return run('git',['-c','safe.directory=*','-C',source,...args],fixture);}
  git('init');git('config','user.name','Cache fixture');git('config','user.email','fixture@example.invalid');
  git('remote','add','origin','https://example.invalid/web.git');git('add','.');git('commit','-qm','first');
  let commit=git('rev-parse','HEAD');
  function build(name,trace,buildCache=cache){
    const artifact=path.join(host,'build',name),timings=path.join(host,'build',name+'.json');
    fs.mkdirSync(path.dirname(artifact),{recursive:true});
    const output=run(process.execPath,[path.join(host,'tool/web_assets.cjs'),'build','--mode','release','--commit',commit,'--vite-mode','production',
      '--offline','true','--cache-directory',buildCache,'--artifact',artifact,'--timings',timings],host,{...process.env,CODEX_TOOL_CALL_ID:trace});
    return {output,artifact,timing:JSON.parse(fs.readFileSync(timings))};
  }
  const cold=build('cold','first-terminal');assert.equal(cold.timing.cacheHit,false);
  const warm=build('warm','second-terminal');assert.equal(warm.timing.cacheHit,true);
  assert.equal(fs.readFileSync(path.join(warm.artifact,'index.html'),'utf8'),'first-source');
  fs.appendFileSync(path.join(cache,'artifacts',cold.timing.cacheKey,'index.html'),'corrupt');
  const repaired=build('repaired','third-terminal');assert.equal(repaired.timing.cacheHit,false);
  assert.match(repaired.output,/dependency cache HIT/);assert(!repaired.timing.timings.some(item=>item.name==='npm-ci'));
  write(path.join(source,'src/input.txt'),'changed-source');git('add','.');git('commit','-qm','source-only');commit=git('rev-parse','HEAD');
  const changed=build('changed','fourth-terminal');assert.equal(changed.timing.cacheHit,false);
  assert.match(changed.output,/dependency cache HIT/);assert.equal(fs.readFileSync(path.join(changed.artifact,'index.html'),'utf8'),'changed-source');
  write(path.join(source,'vendor/vite/package.json'),JSON.stringify({name:'vite',version:'1.0.1'}));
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
    if(index)assert.match(result.output,/dependency cache HIT/);
  }
  console.log('Web cache integration passed: separate terminals, corrupt artifact recovery, dependency reuse/invalidation, shallow fetched commits and reused sandboxes');
}finally{
  if(!path.resolve(fixtureDirectory).startsWith(path.resolve(os.tmpdir())+path.sep))throw Error('Unsafe fixture cleanup');
  fs.rmSync(fixtureDirectory,{recursive:true,force:true});
}
