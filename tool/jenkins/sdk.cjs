const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {spawnSync}=require('node:child_process');
const read=file=>JSON.parse(fs.readFileSync(file,'utf8').replace(/^\uFEFF/,''));
function inspect(root,architecture,policy,run=spawnSync) {
  root=fs.realpathSync(root);
  if(!['arm64','x64'].includes(architecture))throw Error('Unsupported SDK architecture');
  const flutter=path.join(root,'bin/flutter.bat'),dart=path.join(root,'bin/cache/dart-sdk/bin/dart.exe');
  if(!fs.existsSync(flutter))throw Error('Flutter launcher missing');
  const version=read(path.join(root,'bin/cache/flutter.version.json'));
  for(const [field,expected] of Object.entries({frameworkVersion:policy.flutterVersion,dartSdkVersion:policy.dartVersion,frameworkRevision:policy.frameworkRevision,engineRevision:policy.engineRevision})) {
    if(version[field]!==expected)throw Error(`SDK ${field} mismatch; expected ${expected}`);
  }
  const bytes=fs.readFileSync(dart),pe=bytes.length>=64?bytes.readUInt32LE(0x3c):-1;
  if(pe<0||pe+6>bytes.length||bytes.readUInt16LE(0)!==0x5a4d||bytes.readUInt32LE(pe)!==0x4550||bytes.readUInt16LE(pe+4)!==({arm64:0xaa64,x64:0x8664})[architecture])throw Error('Dart executable architecture mismatch');
  const result=run(dart,['--version'],{encoding:'utf8',windowsHide:true,timeout:30000});
  if(result.status!==0||!`${result.stdout}${result.stderr}`.includes(`on "windows_${architecture}"`))throw Error('Dart executable probe failed or timed out');
  return {root,architecture,flutterVersion:version.frameworkVersion,dartVersion:version.dartSdkVersion,frameworkRevision:version.frameworkRevision,engineRevision:version.engineRevision,dartSha256:crypto.createHash('sha256').update(bytes).digest('hex')};
}
function resolve(configured,architecture,policy,registry,probe=inspect) {
  const pinned=registry?.sdks?.[architecture];
  if(registry && (registry.schemaVersion!==1||!pinned))throw Error(`SDK registry has no ${architecture} pin`);
  const exists=configured && fs.existsSync(path.join(configured,'bin/flutter.bat'));
  const selected=exists?configured:pinned?.root;
  if(!selected)throw Error(`${architecture} SDK missing; register a verified SDK with configure-environment.ps1`);
  const sdk=probe(selected,architecture,policy);
  if(pinned && ['flutterVersion','dartVersion','frameworkRevision','engineRevision','dartSha256'].some(key=>sdk[key]!==pinned[key]))throw Error(`${architecture} SDK differs from registered identity; explicitly register the replacement`);
  // Never scan disk or select an unregistered version on a missing path.
  return {...sdk,configuredRoot:configured||null,repaired:!exists};
}
module.exports={inspect,resolve};
if(require.main===module) {
  try {
    const [mode,policyFile,inputFile,outputFile]=process.argv.slice(2),policy=read(policyFile),input=read(inputFile);
    let result;
    if(mode==='register')result={schemaVersion:1,registeredAt:new Date().toISOString(),sdks:Object.fromEntries(Object.entries(input).filter(([,root])=>root).map(([arch,root])=>[arch,inspect(root,arch,policy)]))};
    else if(mode==='check')result={schemaVersion:1,sdks:Object.fromEntries(Object.entries(input.roots).map(([arch,root])=>[arch,resolve(root,arch,policy,input.registry?read(input.registry):null)]))};
    else throw Error('Expected register or check');
    fs.writeFileSync(outputFile,JSON.stringify(result,null,2)+'\n');
  }catch(error){console.error('[environment] '+error.message);process.exitCode=1;}
}
