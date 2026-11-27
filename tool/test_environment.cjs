const test=require('node:test'),assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),os=require('node:os');
const {inspect,resolve}=require('./jenkins/sdk.cjs');
const {runWithNetworkRetry}=require('./network_retry.cjs');
const policy=require('../config/build-environment.json');
function fixture(t,arch='x64') {
  const root=fs.mkdtempSync(path.join(os.tmpdir(),'si-sdk-'));
  t.after(()=>fs.rmSync(root,{recursive:true,force:true}));
  fs.mkdirSync(path.join(root,'bin/cache/dart-sdk/bin'),{recursive:true});
  fs.writeFileSync(path.join(root,'bin/flutter.bat'),'fixture');
  fs.writeFileSync(path.join(root,'bin/cache/flutter.version.json'),JSON.stringify({frameworkVersion:policy.flutterVersion,dartSdkVersion:policy.dartVersion,frameworkRevision:policy.frameworkRevision,engineRevision:policy.engineRevision}));
  const bytes=Buffer.alloc(128);bytes.writeUInt16LE(0x5a4d);bytes.writeUInt32LE(64,0x3c);bytes.writeUInt32LE(0x4550,64);bytes.writeUInt16LE(arch==='x64'?0x8664:0xaa64,68);
  fs.writeFileSync(path.join(root,'bin/cache/dart-sdk/bin/dart.exe'),bytes);
  const run=()=>({status:0,stdout:`Dart SDK ${policy.dartVersion} on "windows_${arch}"`,stderr:''});
  return {root,probe:(r,a,p)=>inspect(r,a,p,run)};
}
test('missing SDK uses only a registered verified identity; ambiguity never triggers disk search',t=>{
  const {root,probe}=fixture(t),pin=probe(root,'x64',policy),registry={schemaVersion:1,sdks:{x64:pin}};
  assert.equal(resolve(root,'x64',policy,registry,probe).repaired,false);
  const result=resolve(path.join(root,'removed'),'x64',policy,registry,probe);
  assert(result.repaired);assert.equal(result.root,pin.root);
  assert.throws(()=>resolve(path.join(root,'removed'),'x64',policy,null,probe),/missing/);
  assert.throws(()=>resolve(root,'arm64',policy,registry,probe),/no arm64 pin/);
  const dart=path.join(root,'bin/cache/dart-sdk/bin/dart.exe');fs.appendFileSync(dart,'changed');
  assert.throws(()=>resolve(root,'x64',policy,registry,probe),/registered identity/);
});
test('wrong architecture, wrong version and a failed executable probe block the build',t=>{
  const {root,probe}=fixture(t);
  assert.throws(()=>probe(root,'arm64',policy),/architecture/);
  assert.throws(()=>inspect(root,'x64',policy,()=>({status:null,error:{code:'ETIMEDOUT'}})),/probe/);
  assert.throws(()=>probe(root,'x64',{...policy,flutterVersion:'0.0.0'}),/frameworkVersion/);
});
test('retry is bounded and restricted to transient network failures',()=>{
  const silent={log:()=>{},wait:()=>{}};
  let calls=0;
  const result=runWithNetworkRetry(()=>++calls<3?{status:1,stderr:'Recv failure: Connection was reset'}:{status:0},silent);
  assert.equal(result.status,0);assert.equal(calls,3);
  calls=0;runWithNetworkRetry(()=>{calls++;return {status:1,stderr:'Failed to connect'}},silent);assert.equal(calls,3);
  for(const message of ['Authentication failed','HTTP 403','couldn\'t find remote ref main','Expected windows_x64 SDK','compiler error C1234','Test assertion failed','SSL certificate problem']){
    calls=0;runWithNetworkRetry(()=>{calls++;return {status:1,stderr:message}},silent);assert.equal(calls,1,message);
  }
});
