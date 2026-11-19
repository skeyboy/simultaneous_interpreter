const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {seal,verify}=require('./generated_sources.cjs');
const {syncTree}=require('./jenkins/sync-native-cache.cjs');
const {tree,verify:verifyWeb}=require('./web_assets.cjs');
const directory=fs.mkdtempSync(path.join(os.tmpdir(),'si-generated-test-'));
function write(file,text){fs.mkdirSync(path.dirname(file),{recursive:true});fs.writeFileSync(file,text);}
try{
  const source=path.join(directory,'source'),target=path.join(directory,'native');
  write(path.join(source,'tool/generate.dart'),'generator');write(path.join(source,'pubspec.lock'),'lock');write(path.join(source,'lib/model.g.dart'),'generated');
  seal(source);verify(source);
  syncTree(source,target);verify(target);
  write(path.join(target,'.dart_tool/cache.bin'),'keep build cache');
  write(path.join(target,'build/obj.bin'),'keep native object');
  const before=fs.statSync(path.join(target,'lib/model.g.dart')).mtimeMs;
  const warm=syncTree(source,target);assert.equal(warm.copied,0);assert(warm.reused>0);
  assert.equal(fs.statSync(path.join(target,'lib/model.g.dart')).mtimeMs,before);
  write(path.join(target,'lib/model.g.dart'),'tampered');assert.throws(()=>verify(target),/changed/);
  syncTree(source,target);verify(target);
  fs.unlinkSync(path.join(source,'lib/model.g.dart'));write(path.join(source,'lib/replacement.g.dart'),'new generated');seal(source);syncTree(source,target);verify(target);
  assert(!fs.existsSync(path.join(target,'lib/model.g.dart')));assert(fs.existsSync(path.join(target,'build/obj.bin')));assert(fs.existsSync(path.join(target,'.dart_tool/cache.bin')));
  write(path.join(source,'lib/unsealed.dart'),'unverified');assert.throws(()=>verify(source),/set changed/);
  const unowned=path.join(directory,'unowned');write(path.join(unowned,'manual.txt'),'preserve');assert.throws(()=>syncTree(source,unowned),/unowned/);
  const web=path.join(directory,'web'),webTarget=path.join(directory,'cached-web');write(path.join(web,'index.html'),'web');
  write(path.join(web,'web-build.json'),JSON.stringify({schemaVersion:1,appMode:'release',entryPath:'/interpreter',runtimeProfile:'interpreter-production',webCommit:'c'.repeat(40),...tree(web)}));
  syncTree(web,webTarget);verifyWeb(webTarget,'release');assert.equal(fs.readdirSync(webTarget).length,2);
  console.log('Generated-source seals and native cache: tamper/new-file rejection, exact source sync, timestamp reuse and build-cache preservation passed');
}finally{
  if(!path.resolve(directory).startsWith(path.resolve(os.tmpdir())+path.sep))throw Error('Unsafe fixture cleanup');fs.rmSync(directory,{recursive:true,force:true});
}
