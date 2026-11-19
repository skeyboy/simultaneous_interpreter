const fs=require('node:fs'),path=require('node:path');
const {spawnSync}=require('node:child_process');
const {generatedFiles,seal}=require('../generated_sources.cjs');
function prepare(workspace,ciRoot) {
  const app=path.join(workspace,'app'),target=path.join(workspace,'ci-input');
  if(fs.existsSync(target))throw Error('Use a fresh CI input directory');
  fs.mkdirSync(path.join(target,'app'),{recursive:true});
  const listed=spawnSync('git',['-C',app,'ls-files','-z'],{encoding:'utf8'});
  if(listed.status!==0)throw Error('Cannot enumerate pinned application sources');
  for(const relative of listed.stdout.split('\0').filter(Boolean)) {
    if(relative.startsWith('web/'))continue;
    const source=path.resolve(app,relative),destination=path.resolve(target,'app',relative);
    if(!source.startsWith(path.resolve(app)+path.sep)||!destination.startsWith(path.resolve(target,'app')+path.sep))throw Error('Unsafe source input path');
    if(!fs.existsSync(source)||!fs.statSync(source).isFile())continue;
    fs.mkdirSync(path.dirname(destination),{recursive:true});fs.copyFileSync(source,destination);
  }
  fs.cpSync(path.join(ciRoot,'tool'),path.join(target,'app/tool'),{recursive:true});
  fs.cpSync(path.join(ciRoot,'config'),path.join(target,'app/config'),{recursive:true});
  // Include newly generated lib files even when they are not yet tracked by Git.
  for(const relative of generatedFiles(app)) {
    const destination=path.join(target,'app',relative);fs.mkdirSync(path.dirname(destination),{recursive:true});fs.copyFileSync(path.join(app,relative),destination);
  }
  seal(path.join(target,'app'));
  fs.cpSync(ciRoot,path.join(target,'ci'),{recursive:true});
  fs.cpSync(path.join(workspace,'web-artifact'),path.join(target,'web-artifact'),{recursive:true});
  fs.copyFileSync(path.join(workspace,'build-record.json'),path.join(target,'build-record.json'));
  console.log('Prepared one frozen source/Web input for both architecture pipelines');
}
if(require.main===module){try{prepare(process.argv[2],process.argv[3]);}catch(e){console.error(e.message);process.exitCode=1;}}
module.exports={prepare};
