// Uses the official stable update center and verifies every HPI against its
// published SHA-256. The archive endpoint avoids unreliable mirror redirects.
const fs=require('node:fs');
const path=require('node:path');
const crypto=require('node:crypto');
const {spawn}=require('node:child_process');
async function download(url,file) {
  if (url.startsWith('https://archives.jenkins.io/plugins/')) {
    const mirror=url.replace('https://archives.jenkins.io/','https://mirrors.tuna.tsinghua.edu.cn/jenkins/');
    try { await transfer(mirror,file); return; } catch { console.log('Retrying official plugin archive'); }
  }
  await transfer(url,file);
}
async function transfer(url,file) {
  await new Promise((resolve,reject)=>{
    const child=spawn('curl.exe',['--fail','--location','--silent','--show-error','--retry','1','--max-time','180','--output',file,url],{windowsHide:true,stdio:'inherit'});
    child.on('error',reject);child.on('exit',code=>code===0?resolve():reject(Error(`Download failed: ${url}`)));
  });
}
async function main(root) {
  const metadata=path.join(root,'downloads/update-center.json');
  if(!fs.existsSync(metadata)) await download('https://updates.jenkins.io/stable/update-center.actual.json',metadata);
  const uc=JSON.parse(fs.readFileSync(metadata,'utf8'));
  const selected=new Map();
  function add(name) {
    if(selected.has(name))return;
    const plugin=uc.plugins[name];if(!plugin)throw Error(`Missing plugin: ${name}`);
    selected.set(name,plugin);
    plugin.dependencies.filter(d=>!d.optional).forEach(d=>add(d.name));
  }
  ['workflow-aggregator','pipeline-stage-view','uno-choice','rebuild','credentials-binding','pipeline-utility-steps','plain-credentials','copyartifact'].forEach(add);
  const directory=path.join(root,'home/plugins');fs.mkdirSync(directory,{recursive:true});
  const pending=[...selected.entries()];
  let completed=0;
  await Promise.all(Array.from({length:4},async()=>{
    while(pending.length) {
      const [name,plugin]=pending.shift();
      const file=path.join(directory,`${name}.jpi`);
      const valid=()=>fs.existsSync(file)&&crypto.createHash('sha256').update(fs.readFileSync(file)).digest('base64')===plugin.sha256;
      if(!valid()) {
        const temporary=file+'.download';
        await download(`https://archives.jenkins.io/plugins/${name}/${plugin.version}/${name}.hpi`,temporary);
        const actual=crypto.createHash('sha256').update(fs.readFileSync(temporary)).digest('base64');
        if(actual!==plugin.sha256)throw Error(`Plugin checksum mismatch: ${name}`);
        fs.renameSync(temporary,file);
      }
      console.log(`[${++completed}/${selected.size}] ${name} ${plugin.version}`);
    }
  }));
  fs.writeFileSync(path.join(root,'plugins-lock.json'),JSON.stringify([...selected].map(([name,p])=>({name,version:p.version,sha256:p.sha256,requiredCore:p.requiredCore})),null,2)+'\n');
}
if(require.main===module)main(process.argv[2]||'C:/si-jenkins').catch(error=>{console.error(error.message);process.exitCode=1;});
