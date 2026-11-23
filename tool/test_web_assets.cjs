const assert=require('node:assert/strict');
const fs=require('node:fs');
const os=require('node:os');
const path=require('node:path');
const {tree,verify}=require('./web_assets.cjs');
const {encode,decode,safeName}=require('./web_zip.cjs');
const {createHash}=require('node:crypto');
const directory=fs.mkdtempSync(path.join(os.tmpdir(),'si-artifact-'));
try{
  fs.mkdirSync(path.join(directory,'static/js'),{recursive:true});
  fs.writeFileSync(path.join(directory,'index.html'),'<script src="/static/js/main.js"></script>');
  fs.writeFileSync(path.join(directory,'static/js/main.js'),'console.log(1)');
  const manifest={schemaVersion:1,appMode:'release',entryPath:'/interpreter',runtimeProfile:'interpreter-production',webCommit:'a'.repeat(40),...tree(directory)};
  fs.writeFileSync(path.join(directory,'web-build.json'),JSON.stringify(manifest));
  assert.equal(verify(directory,'release').resourceSha256,manifest.resourceSha256);
  const bytes=encode(new Map([
    ['index.html',fs.readFileSync(path.join(directory,'index.html'))],
    ['static/js/main.js',fs.readFileSync(path.join(directory,'static/js/main.js'))],
    ['web-build.json',Buffer.from(JSON.stringify(manifest))],
  ]));
  assert.equal(decode(bytes).get('static/js/main.js').toString(),'console.log(1)');
  const zipped=path.join(directory,'zip-pair');fs.mkdirSync(zipped);
  fs.writeFileSync(path.join(zipped,'web.zip'),bytes);
  fs.writeFileSync(path.join(zipped,'web-build.json'),JSON.stringify({...manifest,packageFormat:'zip-v1',archiveSha256:createHash('sha256').update(bytes).digest('hex'),archiveBytes:bytes.length}));
  assert.equal(verify(zipped,'release').resourceSha256,manifest.resourceSha256);
  fs.writeFileSync(path.join(zipped,'old.zip'),'stale');
  assert.throws(()=>verify(zipped,'release'),/Unexpected/);
  fs.unlinkSync(path.join(zipped,'old.zip'));
  fs.appendFileSync(path.join(zipped,'web.zip'),'corrupt');
  assert.throws(()=>verify(zipped,'release'),/hash/);
  for(const name of ['../escape','/absolute','x\\y','x:stream','con.txt','folder/../x','folder./x'])assert.equal(safeName(name),false);
  fs.rmSync(zipped,{recursive:true});
  assert.throws(()=>verify(directory,'debug'),/identity/);
  fs.writeFileSync(path.join(directory,'static/js/main.js'),'tampered');
  assert.throws(()=>verify(directory,'release'),/contents/);
  fs.writeFileSync(path.join(directory,'static/js/main.js'),'console.log(1)');
  fs.writeFileSync(path.join(directory,'static/js/old.js'),'stale');
  assert.throws(()=>verify(directory,'release'),/contents/);
  console.log('Web artifact identity, tamper and stale-file checks passed');
}finally{fs.rmSync(directory,{recursive:true,force:true});}
