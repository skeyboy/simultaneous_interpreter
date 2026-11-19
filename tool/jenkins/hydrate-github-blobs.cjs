// Read-only GitHub API fallback for partial-clone blobs. Credentials stay in
// memory and come from the same Git credential helper used for repository access.
const {spawnSync}=require('node:child_process');
const crypto=require('node:crypto');
async function hydrate(directory,objects) {
  const origin=spawnSync('git',['-C',directory,'remote','get-url','origin'],{encoding:'utf8'});
  const match=origin.stdout.trim().match(/^https:\/\/github\.com\/([\w.-]+)\/([\w.-]+?)(?:\.git)?$/);
  if(origin.status!==0 || !match)throw Error('GitHub API fallback requires an HTTPS github.com repository');
  const repository=`${match[1]}/${match[2]}`;
  const credential=spawnSync('git',['credential','fill'],{encoding:'utf8',input:`protocol=https\nhost=github.com\npath=${repository}.git\n\n`,env:{...process.env,GIT_TERMINAL_PROMPT:'0',GCM_INTERACTIVE:'never'},windowsHide:true});
  const token=credential.stdout.split(/\r?\n/).find(line=>line.startsWith('password='))?.slice('password='.length);
  if(credential.status!==0 || !token)throw Error('No cached GitHub credential for read-only blob hydration');
  const pending=[...new Set(objects)];
  if(pending.some(sha=>!/^[0-9a-f]{40}$/.test(sha)))throw Error('Invalid Git blob identity');
  let completed=0;
  await Promise.all(Array.from({length:4},async()=>{
    while(pending.length) {
      const sha=pending.shift();let blob;
      for(let attempt=1;attempt<=3;attempt++) {
        try {
          const response=await fetch(`https://api.github.com/repos/${repository}/git/blobs/${sha}`,{headers:{Authorization:`Bearer ${token}`,Accept:'application/vnd.github+json','User-Agent':'simultaneous-interpreter-ci'},signal:AbortSignal.timeout(30000)});
          if(!response.ok)throw Error(`GitHub blob request failed (HTTP ${response.status})`);
          const json=await response.json();
          if(json.encoding!=='base64'||json.sha!==sha)throw Error('Invalid GitHub blob response');
          blob=Buffer.from(json.content,'base64');break;
        }catch(error){if(attempt===3)throw Error(`GitHub blob hydration failed: ${error.message}`);}
      }
      const digest=crypto.createHash('sha1').update(`blob ${blob.length}\0`).update(blob).digest('hex');
      if(digest!==sha)throw Error('GitHub blob content hash mismatch');
      const stored=spawnSync('git',['-C',directory,'hash-object','-w','--stdin'],{input:blob,encoding:'utf8',windowsHide:true});
      if(stored.status!==0||stored.stdout.trim()!==sha)throw Error('Could not persist verified Git blob');
      console.log(`Verified source blob ${++completed}/${objects.length}`);
    }
  }));
}
if(require.main===module) {
  let input='';process.stdin.setEncoding('utf8');process.stdin.on('data',chunk=>input+=chunk);
  process.stdin.on('end',()=>hydrate(process.argv[2],JSON.parse(input)).catch(error=>{console.error(error.message);process.exitCode=1;}));
}
module.exports={hydrate};
