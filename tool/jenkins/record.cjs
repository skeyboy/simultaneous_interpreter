const fs = require('node:fs');
const path = require('node:path');
const {git,atomicJson} = require('./catalog.cjs');
const {resolveScript} = require('../web_script_policy.cjs');
const {runWithNetworkRetry}=require('../network_retry.cjs');
function read(file) { return JSON.parse(fs.readFileSync(file,'utf8').replace(/^\uFEFF/,'')); }
function validateWebRuntime(app) {
  const file=path.join(app,'apps/desktop/web-runtime.json');
  let capability;
  try { capability=read(file); } catch { }
  if(capability?.schemaVersion!==1 || !Array.isArray(capability.packageFormats) || !capability.packageFormats.includes('zip-v1')) {
    throw Error('Application/CI Web format incompatibility: this CI packages zip-v1, but the selected application does not declare ZIP runtime support in apps/desktop/web-runtime.json. Select a current main commit or use a CI snapshot matching the historical application.');
  }
}
function allocateVersion(app,version) {
  const {spawnSync}=require('node:child_process');
  const command='. $env:SI_ALLOCATOR_SCRIPT; $identity=Resolve-WindowsPackageVersion -Workspace $env:SI_ALLOCATOR_WORKSPACE -ReleaseVersion $env:SI_ALLOCATOR_VERSION -StateDirectory $env:SI_ALLOCATOR_STATE; [Console]::WriteLine(($identity | ConvertTo-Json -Compress))';
  const result=spawnSync(process.env.SI_PWSH||'pwsh.exe',['-NoProfile','-EncodedCommand',Buffer.from(command,'utf16le').toString('base64')],{
    encoding:'utf8',windowsHide:true,timeout:30000,env:{...process.env,SI_ALLOCATOR_SCRIPT:path.join(__dirname,'../windows/package_version.ps1'),SI_ALLOCATOR_WORKSPACE:app,SI_ALLOCATOR_VERSION:version,SI_ALLOCATOR_STATE:process.env.SI_VERSION_STATE||''}
  });
  if(result.status!==0)throw Error('Shared Windows package version allocation failed');
  return JSON.parse(result.stdout.trim());
}
function clone(args) {
  const {spawnSync}=require('node:child_process');
  const network=process.env.SI_GIT_PROXY?['-c',`http.proxy=${process.env.SI_GIT_PROXY}`]:[];
  const result=runWithNetworkRetry(()=>spawnSync('git',['-c','http.version=HTTP/1.1',...network,...args],{encoding:'utf8',windowsHide:true,timeout:120000}));
  if(result.status!==0)throw Error(result.stderr||result.error?.message||'Git clone failed');
}
function ensureSnapshot(reference,commit) {
  const {spawnSync}=require('node:child_process');
  const objects=git(reference,['ls-tree','-r','--format=%(objecttype) %(objectname)',commit]).split('\n').filter(line=>line.startsWith('blob ')).map(line=>line.slice(5));
  const checked=spawnSync('git',['-C',reference,'cat-file','--batch-check'],{encoding:'utf8',input:objects.join('\n')+'\n',env:{...process.env,GIT_NO_LAZY_FETCH:'1'},windowsHide:true});
  if(checked.status!==0)throw Error(checked.stderr||'Cannot inspect cached source objects');
  const missing=checked.stdout.split('\n').filter(line=>line.endsWith(' missing')).map(line=>line.split(' ')[0]);
  if(missing.length) {
    console.log(`Fetching ${missing.length} missing source blobs into the persistent Git cache`);
    const origin=git(reference,['remote','get-url','origin']);
    if(origin.startsWith('https://github.com/')) {
      // The API endpoint can remain reachable when the Git transfer endpoint
      // is unavailable. Verify every returned byte against its Git object ID.
      const hydrated=spawnSync(process.execPath,[path.join(__dirname,'hydrate-github-blobs.cjs'),reference],{encoding:'utf8',input:JSON.stringify(missing),stdio:['pipe','inherit','inherit'],windowsHide:true,timeout:180000});
      if(hydrated.status!==0)throw Error('Persistent Git snapshot hydration failed');
    } else git(reference,['fetch','--no-tags','--filter=blob:none','origin','--stdin'],missing.join('\n')+'\n');
  }
}
function checkoutSource(repository, reference, selector, destination, role) {
  let cached=false;
  if(reference && fs.existsSync(reference)) {
    cached=git(reference,['remote','get-url','origin'])===repository;
  }
  if(cached) {
    let commit;
    if(/^[0-9a-f]{40}$/.test(selector)) {
      try { git(reference,['cat-file','-e',`${selector}^{commit}`]);commit=selector; } catch { }
    }
    if(!commit) {
      git(reference,['fetch','--filter=blob:none','--no-tags','origin',selector]);
      commit=git(reference,['rev-parse','--verify','FETCH_HEAD^{commit}']);
    }
    // Keep exact historical commits reachable even after branch force-pushes.
    git(reference,['update-ref',`refs/si-builds/${process.env.BUILD_NUMBER}-${role}`,commit]);
    ensureSnapshot(reference,commit);
    clone(['clone','--shared','--single-branch','--no-checkout',reference,destination]);
    git(destination,['remote','set-url','origin',repository]);
    git(destination,['config','remote.origin.promisor','true']);
    git(destination,['config','remote.origin.partialclonefilter','blob:none']);
    git(destination,['checkout','--detach',commit]);
    return commit;
  }
  clone(['clone','--filter=blob:none','--single-branch','--no-checkout',repository,destination]);
  git(destination,['fetch','--filter=blob:none','--no-tags','origin',selector]);
  const commit=git(destination,['rev-parse','--verify','FETCH_HEAD^{commit}']);
  git(destination,['checkout','--detach',commit]);
  return commit;
}
function resolve(workspace, ciRoot) {
  const config=read(path.join(ciRoot,'config/web-build.json'));
  let requested={appRef:process.env.APP_REF||'main',webBranch:process.env.WEB_BRANCH,buildMode:process.env.BUILD_MODE,npmScript:process.env.WEB_SCRIPT};
  const sourceBuild=process.env.SOURCE_BUILD||'';
  let previous;
  if(sourceBuild) {
    if(!/^[1-9]\d*$/.test(sourceBuild)) throw Error('Invalid source build number');
    previous=read(path.join(process.env.SI_RECORDS,`${sourceBuild}.json`));
    if(previous.schemaVersion!==1 || previous.startupMode!=='bundled-assets') throw Error('Unsupported source record');
    requested={appRef:previous.appCommit,webBranch:previous.webBranch,buildMode:previous.buildMode,npmScript:previous.npmScript.name};
  }
  if(!['debug','release'].includes(requested.buildMode)) throw Error('Invalid application build mode');
  if(!/^[a-zA-Z0-9][a-zA-Z0-9/._-]{0,160}$/.test(requested.appRef) || requested.appRef.includes('..')) throw Error('Invalid application ref');
  git(workspace,['check-ref-format',`refs/heads/${requested.webBranch}`]);
  const app=path.join(workspace,'app');
  if(fs.existsSync(app)) throw Error('Application directory already exists; use a clean build workspace');
  const appSelector=previous ? previous.appCommit : (requested.appRef.match(/^[0-9a-f]{40}$/) ? requested.appRef : `refs/heads/${requested.appRef}`);
  const appCommit=checkoutSource(process.env.SI_APP_REPOSITORY,process.env.SI_APP_REFERENCE,appSelector,app,'app');
  // Validate the selected application itself before overlaying CI tools,
  // building Web resources, allocating a version or scheduling native jobs.
  validateWebRuntime(app);
  const web=path.join(workspace,'web-source');
  const webCommit=checkoutSource(config.webRepositoryUrl+'.git',process.env.SI_CATALOG_GIT,previous ? previous.webCommit : `refs/heads/${requested.webBranch}`,web,'web');
  if(!/^[0-9a-f]{40}$/.test(webCommit)) throw Error('Invalid Web commit');
  const npmScript=resolveScript(config,read(path.join(web,'package.json')),requested.npmScript);
  if(previous && npmScript.sha256!==previous.npmScript.sha256) throw Error('Historical script identity mismatch');
  const match=fs.readFileSync(path.join(app,'apps/desktop/pubspec.yaml'),'utf8').match(/^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$/m);
  if(!match) throw Error('Invalid application version');
  const version=process.env.APP_VERSION || previous?.version || match[1];
  if(!/^\d+\.\d+\.\d+$/.test(version)) throw Error('Invalid version override');
  const buildNumber=allocateVersion(app,version).BuildNumber;
  if(!Number.isInteger(buildNumber)||buildNumber<1||buildNumber>65535) throw Error('Windows build number exhausted or invalid');
  const record={schemaVersion:1,buildId:process.env.BUILD_NUMBER,sourceBuild:sourceBuild||null,status:'resolved',startedAt:new Date().toISOString(),
    appBranch:previous?.appBranch||requested.appRef,appCommit,webBranch:requested.webBranch,webCommit,buildMode:requested.buildMode,npmScript,
    version,buildNumber,fullVersion:`${version}+${buildNumber}`,architecture:process.env.TARGET_ARCH||'arm64',startupMode:'bundled-assets',
    pipelineRevision:process.env.SI_PIPELINE_REVISION,webPackageFormat:'zip-v1',buildUrl:process.env.BUILD_URL};
  const sdkReport=path.join(workspace,'environment/sdks.json');
  if(fs.existsSync(sdkReport))record.sdkSelection=read(sdkReport);
  if(!['x64','arm64','universal'].includes(record.architecture)) throw Error('Invalid architecture');
  atomicJson(path.join(workspace,'build-record.json'),record);
  atomicJson(path.join(process.env.SI_RECORDS,`${record.buildId}.json`),record);
  console.log(`Resolved ${record.fullVersion} ${record.buildMode}; app ${appCommit}; Web ${webCommit}; npm ${npmScript.name}`);
}
if(require.main===module) {try {resolve(process.argv[2],process.argv[3]);} catch(error){console.error(error.message);process.exitCode=1;}}
module.exports={resolve,ensureSnapshot,validateWebRuntime};
