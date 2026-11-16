const assert=require('node:assert/strict');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
const {tree,verify}=require('./web_assets.cjs');
const directory=fs.mkdtempSync(path.join(os.tmpdir(),'si-artifact-'));
try{
  fs.mkdirSync(path.join(directory,'static/js'),{recursive:true});
  fs.writeFileSync(path.join(directory,'index.html'),'<script src="/static/js/main.js"></script>');
  fs.writeFileSync(path.join(directory,'static/js/main.js'),'console.log(1)');
  const manifest={schemaVersion:1,appMode:'release',entryPath:'/interpreter',runtimeProfile:'interpreter-production',webCommit:'a'.repeat(40),...tree(directory)};
  fs.writeFileSync(path.join(directory,'web-build.json'),JSON.stringify(manifest));
  assert.equal(verify(directory,'release').resourceSha256,manifest.resourceSha256);
  assert.throws(()=>verify(directory,'debug'),/identity/);
  fs.writeFileSync(path.join(directory,'static/js/main.js'),'tampered');
  assert.throws(()=>verify(directory,'release'),/contents/);
  fs.writeFileSync(path.join(directory,'static/js/main.js'),'console.log(1)');
  fs.writeFileSync(path.join(directory,'static/js/old.js'),'stale');
  assert.throws(()=>verify(directory,'release'),/contents/);
  console.log('Web artifact identity, tamper and stale-file checks passed');
}finally{fs.rmSync(directory,{recursive:true,force:true});}
