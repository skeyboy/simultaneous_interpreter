const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const cache = require('./web_build_cache.cjs');
const {tree, verify} = require('./web_assets.cjs');
const directory = fs.mkdtempSync(path.join(os.tmpdir(),'si-cache-test-'));
try {
  assert.equal(cache.environmentIdentity({B:'2',A:'1'}),cache.environmentIdentity({A:'1',B:'2'}));
  assert.notEqual(cache.environmentIdentity({VITE_API:'a'}),cache.environmentIdentity({VITE_API:'b'}));
  assert.equal(cache.environmentIdentity({VITE_API:'a',CODEX_TOOL_CALL_ID:'first'}),cache.environmentIdentity({VITE_API:'a',CODEX_TOOL_CALL_ID:'second'}));
  const key = cache.digest({commit:'a'.repeat(40),mode:'release'});
  const source = path.join(directory,'source');
  const target = path.join(directory,'cache',key);
  fs.mkdirSync(source);
  fs.writeFileSync(path.join(source,'index.html'),'original');
  fs.writeFileSync(path.join(source,'web-build.json'),JSON.stringify({schemaVersion:1,appMode:'release',entryPath:'/interpreter',
    runtimeProfile:'interpreter-production',webCommit:'a'.repeat(40),cacheKey:key,...tree(source)}));
  cache.withCacheLock(directory, () => {
    assert.throws(() => cache.withCacheLock(directory,()=>{}),/busy/);
    cache.publishArtifact(source,target,verify,'release');
    assert.equal(cache.readArtifact(target,'release',key,verify).cacheKey,key);
    assert.equal(cache.readArtifact(target,'debug',key,verify),null);
    assert.equal(cache.readArtifact(target,'release','wrong-key',verify),null);
    fs.writeFileSync(path.join(target,'index.html'),'corrupt');
    assert.equal(cache.readArtifact(target,'release',key,verify),null);
    cache.publishArtifact(source,target,verify,'release');
    assert.equal(cache.readArtifact(target,'release',key,verify).cacheKey,key);
    fs.unlinkSync(path.join(target,'index.html'));
    assert.equal(cache.readArtifact(target,'release',key,verify),null);
  });
  assert.throws(()=>cache.withCacheLock(directory,()=>{throw Error('failure');}),/failure/);
  assert(!fs.existsSync(path.join(directory,'cache.lock')));
  console.log('Web cache: environment invalidation, corruption, missing output, mode/key isolation, publication and lock checks passed');
} finally {
  if (!path.resolve(directory).startsWith(path.resolve(os.tmpdir())+path.sep)) throw Error('Unsafe fixture directory');
  fs.rmSync(directory,{recursive:true,force:true});
}
