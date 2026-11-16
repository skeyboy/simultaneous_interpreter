const assert=require('node:assert/strict');
const {imports,isDebugRuntime,audit}=require('./windows/pe_dependencies.cjs');
const fs=require('node:fs'),os=require('node:os'),path=require('node:path');
function fixture(name,delay=false){
 const b=Buffer.alloc(2048);b.writeUInt16LE(0x5a4d,0);b.writeUInt32LE(0x80,0x3c);b.writeUInt32LE(0x4550,0x80);b.writeUInt16LE(1,0x86);b.writeUInt16LE(240,0x94);
 const o=0x98;b.writeUInt16LE(0x20b,o);b.writeBigUInt64LE(0x140000000n,o+24);b.writeUInt32LE(0x200,o+60);b.writeUInt32LE(16,o+108);
 const s=o+240;b.writeUInt32LE(1024,s+8);b.writeUInt32LE(0x1000,s+12);b.writeUInt32LE(1024,s+16);b.writeUInt32LE(0x200,s+20);
 const d=o+112+(delay?13:1)*8;b.writeUInt32LE(0x1000,d);b.writeUInt32LE(delay?64:40,d+4);
 if(delay){b.writeUInt32LE(1,0x200);b.writeUInt32LE(0x1100,0x204);}else b.writeUInt32LE(0x1100,0x20c);
 b.write(name+'\0',0x300,'ascii');return b;
}
for(const delay of [false,true]){
 for(const name of ['VCRUNTIME140_1D.dll','MSVCP140D.dll','ucrtbased.dll']){assert.deepEqual(imports(fixture(name,delay)),[{name,delay}]);assert.ok(isDebugRuntime(name));}
 assert.equal(isDebugRuntime(imports(fixture('VCRUNTIME140_1.dll',delay))[0].name),false);
}
assert.throws(()=>imports(Buffer.alloc(10)),/PE/);
assert.throws(()=>imports(fixture('x.dll').subarray(0,300)),/PE/);
const directory=fs.mkdtempSync(path.join(os.tmpdir(),'si-pe-test-'));
try{fs.writeFileSync(path.join(directory,'VCRUNTIME140D.dll'),fixture('KERNEL32.dll'));assert.equal(audit(directory).passed,false);}
finally{fs.rmSync(directory,{recursive:true,force:true});}
console.log('PE import audit: normal/delay imports, Debug CRT rejection, release CRT acceptance and truncated input passed.');
