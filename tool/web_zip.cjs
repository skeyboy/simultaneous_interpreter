// Canonical ZIP32 files: UTF-8 names, deflate, fixed timestamp, no links.
const zlib=require('node:zlib');
function safeName(name) {
  return typeof name==='string' && !/[\\:\x00-\x1f<>"|?*]/.test(name) &&
    name.split('/').every(p=>p && p!=='.' && p!=='..' && !/[. ]$/.test(p) && !/^(con|prn|aux|nul|com[1-9]|lpt[1-9])(?:\.|$)/i.test(p));
}
function encode(entries) {
  const parts=[], central=[];let offset=0;
  for(const [name,bytes] of entries) {
    if(!safeName(name))throw Error('Unsafe ZIP path');
    const filename=Buffer.from(name), compressed=zlib.deflateRawSync(bytes), crc=zlib.crc32(bytes);
    const local=Buffer.alloc(30);local.writeUInt32LE(0x04034b50);local.writeUInt16LE(20,4);local.writeUInt16LE(0x800,6);local.writeUInt16LE(8,8);local.writeUInt16LE(33,12);
    local.writeUInt32LE(crc,14);local.writeUInt32LE(compressed.length,18);local.writeUInt32LE(bytes.length,22);local.writeUInt16LE(filename.length,26);
    const header=Buffer.alloc(46);header.writeUInt32LE(0x02014b50);header.writeUInt16LE(20,4);header.writeUInt16LE(20,6);header.writeUInt16LE(0x800,8);header.writeUInt16LE(8,10);header.writeUInt16LE(33,14);
    header.writeUInt32LE(crc,16);header.writeUInt32LE(compressed.length,20);header.writeUInt32LE(bytes.length,24);header.writeUInt16LE(filename.length,28);header.writeUInt32LE(offset,42);
    parts.push(local,filename,compressed);central.push(header,filename);offset+=local.length+filename.length+compressed.length;
  }
  const directory=Buffer.concat(central), end=Buffer.alloc(22);
  if(entries.size>65535 || offset+directory.length>0xffffffff)throw Error('ZIP32 limits exceeded');
  end.writeUInt32LE(0x06054b50);end.writeUInt16LE(entries.size,8);end.writeUInt16LE(entries.size,10);end.writeUInt32LE(directory.length,12);end.writeUInt32LE(offset,16);
  return Buffer.concat([...parts,directory,end]);
}
function decode(bytes) {
  const bad=()=>{throw Error('Invalid Web ZIP contents')};
  if(bytes.length<22)bad();
  const end=bytes.length-22;if(bytes.readUInt32LE(end)!==0x06054b50)bad();
  const count=bytes.readUInt16LE(end+10);let cursor=bytes.readUInt32LE(end+16), total=0;
  const entries=new Map(), names=new Set();
  if(count>20000 || bytes.readUInt16LE(end+4)!==0 || bytes.readUInt16LE(end+6)!==0)bad();
  for(let i=0;i<count;i++) {
    if(cursor+46>end || bytes.readUInt32LE(cursor)!==0x02014b50)bad();
    const flags=bytes.readUInt16LE(cursor+8), method=bytes.readUInt16LE(cursor+10), crc=bytes.readUInt32LE(cursor+16), size=bytes.readUInt32LE(cursor+24), packed=bytes.readUInt32LE(cursor+20);
    const unixType=(bytes.readUInt32LE(cursor+38)>>>16)&0xf000;
    const n=bytes.readUInt16LE(cursor+28), extra=bytes.readUInt16LE(cursor+30), comment=bytes.readUInt16LE(cursor+32), local=bytes.readUInt32LE(cursor+42);
    const name=bytes.subarray(cursor+46,cursor+46+n).toString('utf8');cursor+=46+n+extra+comment;
    if(!safeName(name) || unixType===0xa000 || names.has(name.toLowerCase()) || (flags&1) || ![0,8].includes(method) || (total+=size)>1024*1024*1024 || local+30>end || bytes.readUInt32LE(local)!==0x04034b50)bad();
    names.add(name.toLowerCase());
    const start=local+30+bytes.readUInt16LE(local+26)+bytes.readUInt16LE(local+28);
    if(start+packed>end)bad();
    const compressed=bytes.subarray(start,start+packed), content=method===0?compressed:zlib.inflateRawSync(compressed,{maxOutputLength:Math.max(1,size)});
    if(content.length!==size || zlib.crc32(content)!==crc)bad();entries.set(name,content);
  }
  return entries;
}
module.exports={encode,decode,safeName};
