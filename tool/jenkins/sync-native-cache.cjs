const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const {atomicJson}=require('./catalog.cjs');
const hash=file=>crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
function files(root,relative='') {
  return fs.readdirSync(path.join(root,relative),{withFileTypes:true}).flatMap(entry=>{
    const key=relative?`${relative}/${entry.name}`:entry.name;
    if(entry.isSymbolicLink())throw Error(`Source input links are not allowed: ${key}`);
    if(entry.isDirectory())return files(root,key);
    return entry.isFile()?[key]:[];
  }).sort();
}
function safeFile(root,relative) {
  if(!relative||relative.includes(':')||relative.split(/[\\/]/).some(part=>['..','.git','.dart_tool','build','node_modules','ephemeral','.plugin_symlinks'].includes(part)))throw Error('Unsafe managed source path');
  const target=path.resolve(root,relative);
  if(!target.startsWith(path.resolve(root)+path.sep))throw Error('Managed source path escaped its root');
  return target;
}
function syncTree(source,target) {
  fs.mkdirSync(target,{recursive:true});
  if(fs.lstatSync(target).isSymbolicLink())throw Error('Managed source root cannot be a link');
  // Keep bookkeeping outside the source tree, especially Web bundles whose
  // complete file set is authenticated by web-build.json.
  const stateFile=path.join(path.dirname(target),`.${path.basename(target)}-sources.json`),pendingFile=stateFile+'.pending';
  const legacy=path.join(target,'.si-source-state.json');
  if(!fs.existsSync(stateFile)&&fs.existsSync(legacy)) {
    const old=JSON.parse(fs.readFileSync(legacy));
    if(old.schemaVersion!==1||!Array.isArray(old.files))throw Error('Invalid legacy source ownership state');
    atomicJson(stateFile,old);fs.unlinkSync(legacy);
  }
  const previous=fs.existsSync(stateFile)?JSON.parse(fs.readFileSync(stateFile)):null;
  if(previous && previous.schemaVersion!==1)throw Error('Unsupported managed source state');
  if(!previous && !fs.existsSync(pendingFile) && fs.readdirSync(target).length)throw Error('Refusing to change an unowned native source directory');
  const incoming=files(source).map(relative=>({path:relative,sha256:hash(path.join(source,relative))}));
  const pending=fs.existsSync(pendingFile)?JSON.parse(fs.readFileSync(pendingFile)).files:[];
  atomicJson(pendingFile,{schemaVersion:1,files:incoming});
  const names=new Set(incoming.map(file=>file.path));
  for(const old of [...(previous?.files||[]),...pending]) {
    if(!names.has(old.path)) {
      const obsolete=safeFile(target,old.path);
      if(fs.existsSync(obsolete)) {
        if(!fs.lstatSync(obsolete).isFile())throw Error('Expected an owned regular source file');
        fs.unlinkSync(obsolete);
      }
    }
  }
  let copied=0,reused=0;
  for(const file of incoming) {
    const destination=safeFile(target,file.path);
    if(fs.existsSync(destination)&&fs.lstatSync(destination).isSymbolicLink())throw Error('Managed source file cannot be a link');
    if(fs.existsSync(destination)&&hash(destination)===file.sha256){reused++;continue;}
    fs.mkdirSync(path.dirname(destination),{recursive:true});fs.copyFileSync(path.join(source,file.path),destination);copied++;
  }
  atomicJson(stateFile,{schemaVersion:1,files:incoming});fs.unlinkSync(pendingFile);
  console.log(`Native source sync: copied ${copied}, preserved timestamps for ${reused} unchanged files`);
  return {copied,reused};
}
function prepare(input,base,architecture,mode,sdk,compiler) {
  if(!['x64','arm64'].includes(architecture)||!['debug','release'].includes(mode))throw Error('Invalid native cache target');
  const sdkVersion=path.join(sdk,'bin/cache/flutter.version.json');
  const identity={architecture,mode,sdk:path.resolve(sdk),sdkVersion:fs.existsSync(sdkVersion)?hash(sdkVersion):'missing',lock:hash(path.join(input,'app/pubspec.lock')),compiler,cxxflags:process.env.CXXFLAGS||''};
  const key=crypto.createHash('sha256').update(JSON.stringify(identity)).digest('hex');
  const root=path.join(base,`${architecture==='arm64'?'a':'x'}-${mode==='release'?'r':'d'}-${key.slice(0,12)}`);
  fs.mkdirSync(root,{recursive:true});
  const owner=path.join(root,'managed-native.json');
  if(fs.existsSync(owner)) {if(JSON.parse(fs.readFileSync(owner)).key!==key)throw Error('Native cache identity mismatch');}
  else {if(fs.readdirSync(root).length)throw Error('Native cache is not owned by this pipeline');atomicJson(owner,{schemaVersion:1,key,identity});}
  const sources=syncTree(path.join(input,'app'),path.join(root,'app'));
  const web=syncTree(path.join(input,'web-artifact'),path.join(root,'web-artifact'));
  fs.copyFileSync(path.join(input,'build-record.json'),path.join(root,'build-record.json'));
  fs.writeFileSync(path.join(input,'native-root.txt'),root);
  atomicJson(path.join(input,'cache-sync.json'),{key,root,sources,web});
  console.log(`Persistent native build cache: ${root}`);
  return root;
}
if(require.main===module){try{prepare(...process.argv.slice(2));}catch(e){console.error(e.message);process.exitCode=1;}}
module.exports={syncTree,prepare};
