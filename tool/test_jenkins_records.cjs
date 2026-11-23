const assert=require('node:assert/strict');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
const {spawnSync}=require('node:child_process');
const {sync}=require('./jenkins/catalog.cjs');
const {resolve,validateWebRuntime}=require('./jenkins/record.cjs');
const directory=fs.mkdtempSync(path.join(os.tmpdir(),'si-jenkins-test-'));
function git(cwd,...args){const r=spawnSync('git',['-C',cwd,...args],{encoding:'utf8'});if(r.status!==0)throw Error(r.stderr);return r.stdout.trim();}
function write(file,text){fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,text);}
function init(folder){fs.mkdirSync(folder);git(folder,'init','-b','main');git(folder,'config','user.name','CI test');git(folder,'config','user.email','ci@example.invalid');}
function commit(folder,label){git(folder,'add','.');git(folder,'commit','-qm',label);return git(folder,'rev-parse','HEAD');}
const prior={...process.env};
try{
  const app=path.join(directory,'app'),web=path.join(directory,'web.git'),ci=path.join(directory,'ci');
  init(app);write(path.join(app,'apps/desktop/pubspec.yaml'),'version: 1.2.3+10\n');const legacySha=commit(app,'legacy directory runtime');
  assert.throws(()=>validateWebRuntime(app),/Web format incompatibility/);
  write(path.join(app,'apps/desktop/web-runtime.json'),JSON.stringify({schemaVersion:1,packageFormats:['directory-v1']}));
  assert.throws(()=>validateWebRuntime(app),/Web format incompatibility/);
  write(path.join(app,'apps/desktop/web-runtime.json'),JSON.stringify({schemaVersion:1,packageFormats:['zip-v1']}));
  const appSha=commit(app,'app with ZIP runtime');
  init(web);write(path.join(web,'package.json'),JSON.stringify({scripts:{build:'vite build --mode production','build:test':'vite build --mode development',dev:'vite'}}));const webSha=commit(web,'web');
  // Pack the first spelling before creating the second: packed refs preserve
  // case even on Windows, without requiring a newer reftable-capable Git.
  git(web,'branch','WT');git(web,'pack-refs','--all');git(web,'branch','wt');
  const config={webRepositoryUrl:web.slice(0,-4),npmScripts:{build:{viteMode:'production'},'build:test':{viteMode:'development'}}};
  write(path.join(ci,'config/web-build.json'),JSON.stringify(config));
  const catalog=path.join(directory,'catalog.json'),cache=path.join(directory,'catalog.git');
  delete process.env.SI_WEB_REFERENCE;
  sync(web,cache,catalog,config);
  const options=JSON.parse(fs.readFileSync(catalog));
  assert(options.branches.some(b=>b.name==='WT'));assert(options.branches.some(b=>b.name==='wt'));
  assert.deepEqual(options.branches[0].scripts.map(s=>s.name),['build','build:test']);
  Object.assign(process.env,{APP_REF:'main',WEB_BRANCH:'main',BUILD_MODE:'debug',WEB_SCRIPT:'build:test',BUILD_NUMBER:'1',SOURCE_BUILD:'',APP_VERSION:'',TARGET_ARCH:'arm64',SI_APP_REPOSITORY:app,SI_CATALOG_GIT:cache,SI_RECORDS:path.join(directory,'records'),SI_VERSION_STATE:path.join(directory,'version-state'),SI_PIPELINE_REVISION:'fixture',BUILD_URL:'http://localhost:18080/job/fixture/1/'});
  fs.mkdirSync(process.env.SI_RECORDS);
  const incompatible=path.join(directory,'incompatible');fs.mkdirSync(incompatible);
  process.env.APP_REF=legacySha;
  assert.throws(()=>resolve(incompatible,ci),/Web format incompatibility/);
  assert(!fs.existsSync(path.join(incompatible,'web-source')));
  assert(!fs.existsSync(process.env.SI_VERSION_STATE));
  assert.deepEqual(fs.readdirSync(process.env.SI_RECORDS),[]);
  process.env.APP_REF='main';
  const first=path.join(directory,'first');fs.mkdirSync(first);resolve(first,ci);
  const record=JSON.parse(fs.readFileSync(path.join(first,'build-record.json')));
  assert.equal(record.appCommit,appSha);assert.equal(record.webCommit,webSha);assert.equal(record.fullVersion,'1.2.3+11');
  assert.equal(record.webPackageFormat,'zip-v1');
  write(path.join(web,'new.txt'),'new source');commit(web,'advance web');
  write(path.join(app,'new.txt'),'new source');commit(app,'advance app');
  Object.assign(process.env,{SOURCE_BUILD:'1',BUILD_NUMBER:'2',WEB_BRANCH:'missing-branch',BUILD_MODE:'release',WEB_SCRIPT:'dev'});
  const replay=path.join(directory,'replay');fs.mkdirSync(replay);resolve(replay,ci);
  const restored=JSON.parse(fs.readFileSync(path.join(replay,'build-record.json')));
  assert.equal(restored.appCommit,appSha);assert.equal(restored.webCommit,webSha);assert.equal(restored.buildMode,'debug');assert.equal(restored.npmScript.name,'build:test');assert.equal(restored.fullVersion,'1.2.3+12');
  assert.equal(restored.sourceBuild,'1');
  console.log('Jenkins integration: incompatible historical runtime rejected before Web/version allocation; case-colliding branches, script filtering, pinned source records and replay after branch updates passed');
}finally{
  for(const key of Object.keys(process.env))if(!(key in prior))delete process.env[key];Object.assign(process.env,prior);
  if(!path.resolve(directory).startsWith(path.resolve(os.tmpdir())+path.sep))throw Error('Unsafe fixture cleanup');
  fs.rmSync(directory,{recursive:true,force:true});
}
