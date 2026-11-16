const fs=require('node:fs'),path=require('node:path');
function imports(buffer){
  function check(offset,size){if(!Number.isSafeInteger(offset)||offset<0||offset+size>buffer.length)throw Error('Truncated or invalid PE');}
  const u16=o=>(check(o,2),buffer.readUInt16LE(o)),u32=o=>(check(o,4),buffer.readUInt32LE(o));
  if(u16(0)!==0x5a4d)throw Error('Not a PE executable');
  const pe=u32(0x3c);if(u32(pe)!==0x4550)throw Error('Invalid PE signature');
  const optional=pe+24,magic=u16(optional),is64=magic===0x20b;
  if(!is64&&magic!==0x10b)throw Error('Unknown PE optional header');
  const imageBase=is64?(check(optional+24,8),Number(buffer.readBigUInt64LE(optional+24))):u32(optional+28);
  const directories=optional+(is64?112:96),number=u32(optional+(is64?108:92));
  const sectionStart=optional+u16(pe+20),sections=[];
  for(let i=0;i<u16(pe+6);i++){const at=sectionStart+i*40;check(at,40);sections.push({virtualSize:u32(at+8),rva:u32(at+12),size:u32(at+16),raw:u32(at+20)});}
  function offset(rva){
    if(rva<u32(optional+60)){check(rva,1);return rva;}
    const section=sections.find(s=>rva>=s.rva&&rva<s.rva+Math.max(s.size,s.virtualSize));
    if(!section||rva-section.rva>=section.size)throw Error('Invalid import RVA');
    const at=section.raw+rva-section.rva;check(at,1);return at;
  }
  function name(rva){const at=offset(rva),end=buffer.indexOf(0,at);if(end<at||end-at>4096)throw Error('Invalid import name');return buffer.toString('ascii',at,end);}
  const result=[];
  for(const [index,stride,field,delay]of [[1,20,12,false],[13,32,4,true]]){
    if(number<=index)continue;
    const rva=u32(directories+index*8),size=u32(directories+index*8+4);if(!rva)continue;
    let ended=false;
    for(let i=0;i<Math.min(Math.floor(size/stride)+1,65536);i++){
      const at=offset(rva+i*stride);check(at,stride);
      if(buffer.subarray(at,at+stride).every(byte=>byte===0)){ended=true;break;}
      const value=u32(at+field);if(!value)throw Error('Missing import name');
      const nameRva=delay&&!(u32(at)&1)?value-imageBase:value;
      result.push({name:name(nameRva),delay});
    }
    if(!ended)throw Error('Unterminated import table');
  }
  return result;
}
function isDebugRuntime(name){return /^(?:vcruntime\d+(?:_\d+)*d|msvcp\d+(?:_[a-z0-9]+)*d|msvcr\d+d|concrt\d+d|vccorlib\d+d|ucrtbased)\.dll$/i.test(name);}
function audit(directory){
  const files=[];
  function walk(folder){for(const item of fs.readdirSync(folder,{withFileTypes:true})){const file=path.join(folder,item.name);if(item.isDirectory())walk(file);else if(/\.(exe|dll)$/i.test(item.name)){const dependencies=imports(fs.readFileSync(file));files.push({file:path.relative(directory,file).replaceAll('\\','/'),imports:dependencies,debugRuntime:[...(isDebugRuntime(item.name)?[item.name]:[]),...dependencies.filter(d=>isDebugRuntime(d.name)).map(d=>d.name)]});}}}
  walk(directory);return {schemaVersion:1,passed:files.length>0&&files.every(f=>!f.debugRuntime.length),fileCount:files.length,files};
}
module.exports={imports,isDebugRuntime,audit};
if(require.main===module){try{const report=audit(path.resolve(process.argv[2]));if(process.argv[3])fs.writeFileSync(process.argv[3],JSON.stringify(report,null,2)+'\n');for(const file of report.files.filter(f=>f.debugRuntime.length))console.error(`${file.file}: ${file.debugRuntime.join(', ')}`);console.log(`Native runtime audit: ${report.fileCount} PE files; ${report.passed?'no Debug CRT dependencies':'FAILED'}`);if(!report.passed)process.exitCode=1;}catch(error){console.error(error.message);process.exitCode=1;}}
