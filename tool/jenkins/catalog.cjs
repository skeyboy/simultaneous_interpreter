const fs = require('node:fs');
const path = require('node:path');
const {spawnSync} = require('node:child_process');
const {listScripts} = require('../web_script_policy.cjs');
const {runWithNetworkRetry}=require('../network_retry.cjs');
function git(directory, args, input) {
  const network=process.env.SI_GIT_PROXY?['-c',`http.proxy=${process.env.SI_GIT_PROXY}`]:[];
  const result=runWithNetworkRetry(()=>spawnSync('git', ['-c','http.version=HTTP/1.1',...network,'-C', directory, ...args], {encoding:'utf8', windowsHide:true,timeout:120000,input}),{attempts:['fetch','ls-remote'].includes(args[0])?3:1});
  if(result.status!==0)throw Error(result.stderr || result.error?.message || 'Git failed');
  return result.stdout.trim();
}
function atomicJson(file, data) {
  fs.mkdirSync(path.dirname(file), {recursive:true});
  const pending = `${file}.${process.pid}.tmp`;
  fs.writeFileSync(pending, JSON.stringify(data,null,2)+'\n');
  fs.renameSync(pending,file);
}
function sync(repository, cacheDirectory, output, config) {
  if (!fs.existsSync(cacheDirectory)) {
    const reference = process.env.SI_WEB_REFERENCE;
    const args = reference ? ['-c','safe.directory=*','clone','--single-branch','--bare','--no-hardlinks',reference,cacheDirectory] : ['init','--bare',cacheDirectory];
    const result = spawnSync('git',args,{encoding:'utf8',windowsHide:true});
    if(result.status !== 0) throw Error(result.stderr);
    git(cacheDirectory,reference ? ['remote','set-url','origin',repository] : ['remote','add','origin',repository]);
  }
  if (git(cacheDirectory,['remote','get-url','origin']) !== repository) throw Error('Catalog repository mismatch');
  git(cacheDirectory,['config','remote.origin.promisor','true']);
  git(cacheDirectory,['config','remote.origin.partialclonefilter','blob:none']);
  const remoteBranches=git(cacheDirectory,['ls-remote','--heads','origin']).split('\n').filter(Boolean).map(line=>{
    const [commit,ref]=line.trim().split(/\s+/);return {name:ref.slice('refs/heads/'.length),commit,ref};
  });
  // Windows cannot store refs named WT and wt in the same files backend.
  // Map names to stable hashes; the user-visible name remains in the catalog.
  const crypto=require('node:crypto');
  const specs=remoteBranches.map(b=>`+${b.ref}:refs/si-catalog/${crypto.createHash('sha256').update(b.name).digest('hex')}`);
  // Do not additionally apply remote.origin.fetch: it can recreate WT/wt
  // tracking refs on case-insensitive filesystems, even with explicit specs.
  git(cacheDirectory,['fetch','--filter=blob:none','--no-tags','--refmap=','origin',...specs]);
  const branches = remoteBranches.flatMap(({name,commit})=>{
    try {
      const scripts = listScripts(config,JSON.parse(git(cacheDirectory,['show',`${commit}:package.json`])));
      return scripts.length ? [{name,commit,scripts}] : [];
    } catch { return []; }
  });
  if (!branches.length) throw Error('No compatible Web branches found; keeping previous catalog');
  atomicJson(output,{schemaVersion:1,repository,updatedAt:new Date().toISOString(),branches});
  console.log(`Catalog refreshed: ${branches.length} branches`);
}
if(require.main===module) {
  try {
    const [repository,cacheDirectory,output,configFile] = process.argv.slice(2);
    sync(repository,cacheDirectory,output,JSON.parse(fs.readFileSync(configFile,'utf8')));
  } catch(error) { console.error(error.message);process.exitCode=1; }
}
module.exports={git,atomicJson,sync};
