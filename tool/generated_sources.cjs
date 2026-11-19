const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto');
const digest=file=>crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
function generatedFiles(root) {
  const result=[];
  function visit(directory,relative='') {
    for(const entry of fs.readdirSync(directory,{withFileTypes:true})) {
      const key=relative?`${relative}/${entry.name}`:entry.name;
      if(entry.isDirectory()) {
        if(!['.git','.dart_tool','build','node_modules','ephemeral','.plugin_symlinks'].includes(entry.name))visit(path.join(directory,entry.name),key);
      } else if(entry.isFile() && (key==='tool/generate.dart'||key==='pubspec.lock'||entry.name==='pubspec.yaml'||entry.name==='build.yaml'||(/(^|\/)lib\//.test(key)&&key.endsWith('.dart'))))result.push(key);
    }
  }
  visit(root);return result.sort();
}
function seal(root) {
  const files=generatedFiles(root).map(file=>({path:file,sha256:digest(path.join(root,file))}));
  if(!files.some(file=>file.path==='tool/generate.dart'))throw Error('Generator source is missing');
  fs.writeFileSync(path.join(root,'ci-generated.json'),JSON.stringify({schemaVersion:1,files},null,2)+'\n');
  console.log(`Sealed ${files.length} validated generation inputs and Dart sources`);
}
function verify(root) {
  const manifest=JSON.parse(fs.readFileSync(path.join(root,'ci-generated.json'),'utf8').replace(/^\uFEFF/,''));
  if(manifest.schemaVersion!==1||!Array.isArray(manifest.files)||!manifest.files.length)throw Error('Invalid generated-source seal');
  const expected=generatedFiles(root);
  if(JSON.stringify(expected)!==JSON.stringify(manifest.files.map(file=>file.path)))throw Error('Generated source set changed');
  for(const file of manifest.files) {
    if(digest(path.join(root,file.path))!==file.sha256)throw Error(`Generated source changed: ${file.path}`);
  }
  console.log(`Verified ${manifest.files.length} pre-generated source files; reuse main-pipeline generation`);
}
if(require.main===module){try{const [command,root]=process.argv.slice(2);if(command==='seal')seal(path.resolve(root));else if(command==='verify')verify(path.resolve(root));else throw Error('Use seal or verify');}catch(e){console.error(e.message);process.exitCode=1;}}
module.exports={generatedFiles,seal,verify};
