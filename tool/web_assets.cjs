// Host-side tooling. Never builds in or writes generated files into the Web checkout.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const os = require('node:os');
const {spawnSync} = require('node:child_process');
const {runWithNetworkRetry}=require('./network_retry.cjs');
const root = path.resolve(__dirname, '..');
const cache = require('./web_build_cache.cjs');
const zip = require('./web_zip.cjs');
const {resolveScript,runtimeCommand} = require('./web_script_policy.cjs');
let timings = [];
function timed(name, action) {
  const start = performance.now();
  try { return action(); }
  finally {
    const seconds = Number(((performance.now() - start) / 1000).toFixed(3));
    timings.push({name, seconds}); console.log(`[timing] ${name}: ${seconds}s`);
  }
}
function run(command, args, options = {}) {
  const result = spawnSync(command, args, {encoding: 'utf8', stdio: 'pipe', ...options});
  if (result.status !== 0) throw new Error(`${command} failed (${result.status}): ${result.stderr || result.error || ''}`);
  return (result.stdout || '').trim();
}
function git(cwd, args, options) { return run('git', ['-c', 'safe.directory=*', '-C', cwd, ...args], options); }
function fetchWithRetry(source,args){
  const result=runWithNetworkRetry(()=>spawnSync('git',['-c','safe.directory=*','-C',source,...args],{encoding:'utf8',windowsHide:true,timeout:120000}));
  if(result.status!==0)throw Error(result.stderr||result.error?.message||'Web Git fetch failed');
  if(result.stderr)process.stderr.write(result.stderr);
  return (result.stdout||'').trim();
}
function hash(data) { return crypto.createHash('sha256').update(data).digest('hex'); }
function readJson(file) { return JSON.parse(fs.readFileSync(file,'utf8').replace(/^\uFEFF/,'')); }
function canonicalDirectory(directory) {
  const resolved = fs.realpathSync.native(directory);
  return process.platform === 'win32' ? resolved.toLowerCase() : resolved;
}
function files(directory, relative = '') {
  return fs.readdirSync(path.join(directory, relative), {withFileTypes: true}).flatMap(entry => {
    const key = relative ? `${relative}/${entry.name}` : entry.name;
    if (entry.isSymbolicLink()) throw new Error(`Symlinks are not supported in Web artifacts: ${key}`);
    return entry.isDirectory() ? files(directory, key) : [key];
  }).sort();
}
function tree(directory) {
  const entries = files(directory).filter(key => key !== 'web-build.json').map(key => ({path: key, sha256: hash(fs.readFileSync(path.join(directory, key)))}));
  return {files: entries, resourceSha256: hash(JSON.stringify(entries))};
}
function verify(directory, mode) {
  const manifest = readJson(path.join(directory, 'web-build.json'));
  if (manifest.schemaVersion !== 1 || manifest.appMode !== mode || manifest.entryPath !== (manifest.routerType === 'hash' ? '/#/interpreter' : '/interpreter') ||
      !/^[a-zA-Z0-9_-]{1,80}$/.test(manifest.runtimeProfile) || !/^[0-9a-f]{40}$/.test(manifest.webCommit)) throw new Error('Invalid Web artifact identity');
  if (manifest.packageFormat === 'zip-v1') {
    if (JSON.stringify(files(directory)) !== JSON.stringify(['web-build.json','web.zip'])) throw Error('Unexpected files beside Web ZIP');
    const bytes=fs.readFileSync(path.join(directory,'web.zip'));
    if(bytes.length!==manifest.archiveBytes || hash(bytes)!==manifest.archiveSha256)throw Error('Web ZIP hash mismatch');
    const entries=zip.decode(bytes), inside=JSON.parse(entries.get('web-build.json')?.toString() || '{}');
    const actual=[...entries].filter(([name])=>name!=='web-build.json').sort(([a],[b])=>a<b?-1:a>b?1:0).map(([name,data])=>({path:name,sha256:hash(data)}));
    if(!entries.has('index.html') || JSON.stringify(actual)!==JSON.stringify(manifest.files) || hash(JSON.stringify(actual))!==manifest.resourceSha256 ||
       ['schemaVersion','entryPath','appMode','runtimeProfile','webCommit','resourceSha256'].some(key=>inside[key]!==manifest[key]) ||
       JSON.stringify(inside.files)!==JSON.stringify(actual))throw Error('Web ZIP contents do not match manifest');
    return manifest;
  }
  if (!fs.existsSync(path.join(directory, 'index.html'))) throw new Error('Web index.html is missing');
  const actual = tree(directory);
  if (JSON.stringify(manifest.files) !== JSON.stringify(actual.files) || manifest.resourceSha256 !== actual.resourceSha256) throw new Error('Web artifact contents do not match its manifest');
  return manifest;
}
function installZip(source, mode) {
  const manifest=verify(source,mode), target=path.join(root,'apps/desktop/assets/web',mode);
  if(manifest.packageFormat==='zip-v1'){replaceGenerated(target,source);return;}
  const staging=fs.mkdtempSync(path.join(os.tmpdir(),'si-web-zip-'));
  try {
    const entries=new Map(files(source).map(name=>[name,fs.readFileSync(path.join(source,name))]));
    const bytes=zip.encode(entries);
    fs.writeFileSync(path.join(staging,'web.zip'),bytes);
    fs.writeFileSync(path.join(staging,'web-build.json'),JSON.stringify({...manifest,packageFormat:'zip-v1',archiveSha256:hash(bytes),archiveBytes:bytes.length},null,2)+'\n');
    verify(staging,mode);replaceGenerated(target,staging);
  } finally {fs.rmSync(staging,{recursive:true,force:true});}
}
function replaceGenerated(target, source) {
  const allowed = path.join(root, 'apps', 'desktop', 'assets', 'web') + path.sep;
  if (!target.startsWith(allowed) || !['debug','release'].includes(path.basename(target))) throw new Error('Invalid generated asset target');
  const temporary = `${target}.pending-${crypto.randomUUID()}`, backup = `${target}.backup-${crypto.randomUUID()}`;
  fs.mkdirSync(path.dirname(target), {recursive: true});
  fs.cpSync(source, temporary, {recursive: true});
  const hadOld = fs.existsSync(target);
  try {
    if (hadOld) fs.renameSync(target, backup);
    fs.renameSync(temporary, target);
  } catch (error) {
    if (hadOld && fs.existsSync(backup) && !fs.existsSync(target)) fs.renameSync(backup, target);
    throw error;
  } finally {
    fs.rmSync(temporary, {recursive: true, force: true});
  }
  if (hadOld) fs.rmSync(backup, {recursive: true});
}
function parse(argv) {
  const result = {command: argv[0]};
  for (let i = 1; i < argv.length; i += 2) {
    if (!argv[i].startsWith('--') || argv[i+1] === undefined) throw new Error('Expected --name value');
    result[argv[i].slice(2)] = argv[i+1];
  }
  return result;
}
function main(options) {
  const mode = options.mode || 'release';
  if (!['debug','release'].includes(mode)) throw new Error('Invalid application build mode');
  if (options.command === 'verify') {
    const manifest=verify(path.resolve(options.artifact),mode);
    console.log(JSON.stringify({appMode:manifest.appMode,viteMode:manifest.viteMode,webBranch:manifest.webBranch,webCommit:manifest.webCommit,webRepositoryUrl:manifest.webRepositoryUrl,
      resourceSha256:manifest.resourceSha256,runtimeProfile:manifest.runtimeProfile,fileCount:manifest.files.length,
      packageFormat:manifest.packageFormat,archiveSha256:manifest.archiveSha256,archiveBytes:manifest.archiveBytes})); return;
  }
  if (options.command === 'install') {
    const source = path.resolve(options.artifact); verify(source, mode);
    installZip(source, mode);
    console.log(`Installed ${mode} Web resources`); return;
  }
  if (options.command !== 'build') throw new Error('Expected build, install or verify');
  // Fresh builds must not keep an earlier ZIP available after a failed build.
  fs.rmSync(path.join(root,'apps/desktop/assets/web',mode),{recursive:true,force:true});
  const config = readJson(path.join(root, 'config/web-build.json'));
  if (Number(process.versions.node.split('.')[0]) !== config.nodeMajor) throw new Error(`Use Node ${config.nodeMajor}.x`);
  const npmVersion = run(process.platform === 'win32' ? 'npm.cmd' : 'npm', ['--version'], {shell: process.platform === 'win32'});
  if (Number(npmVersion.split('.')[0]) !== config.npmMajor) throw new Error(`Use npm ${config.npmMajor}.x`);
  const contextFile = path.join(root,'build-source-context.json');
  const context = fs.existsSync(contextFile) ? readJson(contextFile) : {};
  const appBranch = options['app-branch'] || context.appBranch || git(root, ['branch','--show-current']);
  const rule = config.rules.find(rule => rule.appBranch === appBranch && rule.appMode === mode);
  const branch = options.branch || rule?.webBranch;
  let viteMode = options['vite-mode'] || rule?.viteMode;
  if (!options['npm-script'] && (!viteMode || !/^[a-zA-Z0-9_-]+$/.test(viteMode))) throw new Error('Specify --vite-mode or configure an application branch rule');
  if (!options.commit && !branch) throw new Error('No Web branch mapping; specify --branch or --commit');
  const source = path.resolve(options.repository || context.webRepository || path.join(root, 'web/conference-translation-control'));
  if (!fs.existsSync(path.join(source, '.git'))) {
    if (fs.existsSync(source) && fs.readdirSync(source).length) {
      throw new Error(`Web directory is not a Git checkout; preserving its manually placed contents: ${source}. Provide a complete repository with package.json, src and .git.`);
    }
    if (options.repository) throw new Error('Source repository is not initialized');
    git(root, ['submodule','sync','--recursive']);
    git(root, ['submodule','update','--init','--recursive','--','web/conference-translation-control'], {stdio:'inherit'});
  }
  if (!fs.existsSync(path.join(source,'package.json')) || !fs.existsSync(path.join(source,'src'))) throw new Error('Web checkout is missing package.json or src');
  // Untracked caches/builds are neither copied nor removed. Only a committed
  // snapshot is built, so unrelated manually copied artifacts are harmless.
  if (git(source, ['status','--porcelain','--untracked-files=no'])) throw new Error('Web checkout has tracked local changes; refusing to build ambiguous sources');
  // Every actual Web build synchronizes Git first, including explicit-SHA
  // builds. A prebuilt artifact is verified/reused earlier, not rebuilt here.
  console.log(`Updating Web Git origin${branch ? `/${branch}` : ''} before npm build...`);
  const fetchArgs=['fetch','--no-tags','origin'];
  if(branch){
    git(source,['check-ref-format',`refs/heads/${branch}`]);
    fetchArgs.push(`+refs/heads/${branch}:refs/remotes/origin/${branch}`);
  }
  if (options.offline === 'true') {
    if (!options.commit) throw new Error('Offline builds require an explicit complete Web commit');
    console.log('Explicit offline build: skipping remote fetch');
  } else timed('git-fetch', () => fetchWithRetry(source,fetchArgs));
  let commit;
  if (options.commit) {
    if (!/^[0-9a-f]{40}$/.test(options.commit)) throw new Error('--commit requires a complete 40-character SHA');
    try { git(source, ['cat-file','-e', `${options.commit}^{commit}`]); }
    catch (_) {
      if (options.offline === 'true') throw new Error('Offline Web commit is not available locally');
      fetchWithRetry(source, ['fetch','origin',options.commit]);
    }
    commit = options.commit;
  } else {
    commit = git(source, ['rev-parse',`refs/remotes/origin/${branch}^{commit}`]);
  }
  console.log(`Web Git update complete. Branch: ${branch || '(explicit commit)'}. Commit: ${commit}`);
  const packageJson = JSON.parse(git(source,['show',`${commit}:package.json`]));
  const npmScript = options['npm-script'] ? resolveScript(config, packageJson, options['npm-script']) : null;
  if (npmScript) {
    if (options['vite-mode'] && options['vite-mode'] !== npmScript.viteMode) throw Error('npm script and explicit Vite mode disagree');
    viteMode = npmScript.viteMode;
  }
  const artifact = path.resolve(options.artifact || path.join(root,'build/web',mode,'artifact'));
  if (fs.existsSync(artifact)) throw new Error(`Artifact target already exists: ${artifact}; choose a new directory`);
  const cacheDirectory = path.resolve(options['cache-directory'] || path.join(process.env.LOCALAPPDATA || os.homedir(), 'SimultaneousInterpreter', 'build-cache', 'web-v1'));
  if (process.platform === 'win32' && !/^[a-zA-Z]:[\\/]/.test(cacheDirectory)) throw new Error('Web cache must be on a local drive');
  const remoteIdentity = git(source, ['remote','get-url','origin']);
  const toolIdentity = hash(Buffer.concat([fs.readFileSync(__filename), fs.readFileSync(path.join(__dirname, 'web_zip.cjs')), fs.readFileSync(path.join(__dirname, 'web_build_cache.cjs')), fs.readFileSync(path.join(__dirname, 'web_script_policy.cjs'))]));
  const environment = cache.environmentIdentity();
  const identity = {schema:1, repository:hash(remoteIdentity), commit, mode, viteMode, npmScript, node:process.version, npm:npmVersion,
    platform:process.platform, architecture:process.arch, environment, toolIdentity, configuration:hash(JSON.stringify(config))};
  const key = cache.digest(identity);
  const cachedArtifact = path.join(cacheDirectory, 'artifacts', key);
  return cache.withCacheLock(cacheDirectory, () => {
  fs.rmSync(path.join(cacheDirectory,'artifacts'),{recursive:true,force:true});
  const useCache = false; // Every Web source build is fresh; frozen artifacts are installed separately.
  const cachedManifest = useCache ? timed('cache-verify', () => cache.readArtifact(cachedArtifact, mode, key, verify)) : null;
  function installArtifact(sourceArtifact, hit) {
    timed('artifact-install', () => {
      fs.cpSync(sourceArtifact, artifact, {recursive:true});
      const manifest = readJson(path.join(artifact, 'web-build.json'));
      // Application/branch context describes this packaging request. Preserve
      // original compilation provenance separately when sharing Web artifacts.
      manifest.builtFrom = manifest.builtFrom || {appBranch:manifest.appBranch, appCommit:manifest.appCommit, webBranch:manifest.webBranch};
      Object.assign(manifest, {appBranch, appCommit:context.appCommit || git(root,['rev-parse','HEAD']), webBranch:branch || null});
      fs.writeFileSync(path.join(artifact, 'web-build.json'), JSON.stringify(manifest,null,2)+'\n');
      verify(artifact, mode);
      installZip(artifact,mode);
    });
    if (options.timings) fs.writeFileSync(path.resolve(options.timings), JSON.stringify({cacheHit:hit, cacheKey:key, webCommit:commit, timings},null,2)+'\n');
    console.log(`Web artifact: ${artifact}`);
  }
  if (cachedManifest) {
    console.log(`Web artifact cache HIT: ${key}`);
    installArtifact(cachedArtifact, true); return;
  }
  console.log(`Web artifact cache ${useCache ? 'MISS' : 'DISABLED'}: ${key}`);
  const lifecycle = ['preinstall','install','postinstall','prepare'].some(name => packageJson.scripts?.[name]);
  const dependencyInputs = git(source,['ls-tree','-r',commit,'--','package.json','package-lock.json','.npmrc','vendor','patches','scripts']);
  // Unknown local dependency/lifecycle inputs require conservative invalidation.
  const localDependencies = Object.values({...packageJson.dependencies,...packageJson.devDependencies}).filter(value => /^(file:|link:)/.test(value));
  const localPaths = localDependencies.map(value => value.replace(/^(file:|link:)/,''));
  const externalLocalInput = localPaths.some(value => path.isAbsolute(value) || value.replace(/\\/g,'/').split('/').includes('..'));
  const localIdentity = localPaths.length && !externalLocalInput ? git(source,['ls-tree','-r',commit,'--',...localPaths]) : '';
  const nestedModules = git(source,['ls-tree',commit,'--','.gitmodules']);
  const npmConfiguration = run(process.platform === 'win32' ? 'npm.cmd' : 'npm', ['config','list','--json'], {shell:process.platform === 'win32'});
  const dependencyKey = cache.digest({repository:hash(remoteIdentity), dependencyInputs, localIdentity, commit:(lifecycle || externalLocalInput || nestedModules) ? commit : null,
    environment, npmConfiguration:hash(npmConfiguration), node:process.version, npm:npmVersion, platform:process.platform, architecture:process.arch, toolIdentity});
  // A detached, separate clone handles nested modules/LFS without editing the source checkout.
  // npm and Vite run on a local drive even when the host source is on a share.
  const working = useCache ? path.join(cacheDirectory, 'sandboxes', mode, dependencyKey) : path.join(os.tmpdir(), 'si-web-build', mode, crypto.randomUUID());
  fs.mkdirSync(working, {recursive: true});
  try {
  const snapshot = path.join(working,'source');
  const objectSource = context.webObjectRepository || source;
  if (context.webObjectRepository) {
    if (git(objectSource,['remote','get-url','origin']) !== git(source,['remote','get-url','origin'])) throw Error('Persistent Web object repository origin mismatch');
    git(objectSource,['cat-file','-e',`${commit}^{commit}`]);
  }
  timed('source-checkout', () => {
  const ownership = path.join(working,'managed-sandbox.json');
  if (!fs.existsSync(snapshot)) {
    git(root, ['clone','--shared','--no-checkout',objectSource,snapshot], {stdio:'inherit'});
    fs.writeFileSync(ownership, JSON.stringify({snapshot}));
  }
  if (!fs.existsSync(ownership) || readJson(ownership).snapshot !== snapshot || fs.lstatSync(snapshot).isSymbolicLink() ||
      !fs.statSync(path.join(snapshot,'.git')).isDirectory() ||
      canonicalDirectory(git(snapshot,['rev-parse','--show-toplevel'])) !== canonicalDirectory(snapshot)) {
    throw new Error('Refusing to modify an unowned Web sandbox');
  }
  if (context.webObjectRepository) {
    // CI source workspaces are disposable. Borrow from the persistent bare
    // cache, so deleting a completed job cannot break this managed sandbox.
    const objects = path.resolve(objectSource, git(objectSource,['rev-parse','--git-path','objects']));
    fs.writeFileSync(path.join(snapshot,'.git/objects/info/alternates'),objects.replace(/\\/g,'/')+'\n');
  }
  // A shallow source may have fetched this commit without moving HEAD or any
  // local branch. clone alone need not transfer it, even with --shared. Import
  // the exact commit from the local checkout for new and reused sandboxes.
  git(snapshot, ['fetch','--no-tags',source,commit], {stdio:'inherit'});
  // Only this managed sandbox is cleaned. node_modules remains installed.
  if (!snapshot.startsWith(working + path.sep)) throw new Error('Invalid sandbox path');
  git(snapshot, ['clean','-fdx','-e','node_modules/'], {stdio:'inherit'});
  git(snapshot, ['checkout','--force','--detach',commit], {stdio:'inherit'});
  git(snapshot, ['remote','set-url','origin',git(source,['remote','get-url','origin'])]);
  if (fs.existsSync(path.join(snapshot,'.gitmodules'))) git(snapshot,['submodule','update','--init','--recursive'],{stdio:'inherit'});
  if (fs.existsSync(path.join(snapshot,'.gitattributes')) && fs.readFileSync(path.join(snapshot,'.gitattributes'),'utf8').includes('filter=lfs')) git(snapshot,['lfs','pull'],{stdio:'inherit'});
  });
  const npm = process.platform === 'win32' ? 'npm.cmd' : 'npm';
  console.log(`Building ${mode} Web ${commit} with Vite mode ${viteMode}`);
  const dependencyStamp = path.join(working, 'dependencies.json');
  let dependenciesValid = false;
  try {
    dependenciesValid = useCache && readJson(dependencyStamp).key === dependencyKey &&
      fs.existsSync(path.join(snapshot,'node_modules/vite/bin/vite.js')) && fs.existsSync(path.join(snapshot,'node_modules/.package-lock.json')) &&
      run(npm,['ls','--all','--omit=optional','--json'],{cwd:snapshot,shell:process.platform==='win32'}).length > 0;
  } catch (_) { dependenciesValid = false; }
  if (dependenciesValid) console.log('Web dependency cache HIT');
  else timed('npm-ci', () => {
    fs.rmSync(dependencyStamp, {force:true});
    run(npm,['ci','--prefer-offline','--no-audit','--no-fund'],{cwd:snapshot,stdio:'inherit',shell:process.platform==='win32'});
    fs.writeFileSync(dependencyStamp, JSON.stringify({key:dependencyKey}));
  });
  const dist = path.join(working,'dist');
  if (npmScript) {
    // POSIX inline env assignments are invalid in Windows cmd.exe. Adapt only
    // this verified script in the disposable checkout, keeping its original
    // command/SHA in provenance and passing the exact env through spawn.
    const packageFile=path.join(snapshot,'package.json'), originalPackage=fs.readFileSync(packageFile);
    const adapted=JSON.parse(originalPackage);adapted.scripts[npmScript.name]=runtimeCommand(npmScript);
    fs.writeFileSync(packageFile,JSON.stringify(adapted,null,2));
    if(npmScript.postBuild)fs.mkdirSync(path.join(snapshot,'scripts/zip'),{recursive:true});
    try {
    timed('npm-script', () => run(npm, ['run', npmScript.name], {
      cwd:snapshot, stdio:'inherit', shell:process.platform==='win32', env:{...process.env,VITE_ROUTER_TYPE:npmScript.routerType || 'history',...(npmScript.showConsole?{VITE_SHOW_CONSOLE:'true'}:{})}
    }));
    } finally {fs.writeFileSync(packageFile,originalPackage);}
    const output = path.join(snapshot,'dist');
    if (!fs.existsSync(path.join(output,'index.html'))) throw Error('npm script did not produce dist/index.html');
    if (fs.existsSync(dist)) fs.rmSync(dist, {recursive:true,force:true});
    fs.cpSync(output, dist, {recursive:true});
  } else timed('vite-build', () => run(process.execPath,[path.join(snapshot,'node_modules/vite/bin/vite.js'),'build','--mode',viteMode,'--base','/','--outDir',dist,'--emptyOutDir'],{
    cwd:snapshot,stdio:'inherit',env:{...process.env,VITE_ROUTER_TYPE:'history'}
  }));
  const resource = tree(dist);
  const remote=git(source,['remote','get-url','origin']).replace(/^git@github.com:/,'https://github.com/').replace(/\.git$/,'');
  const remoteUrl=new URL(remote);remoteUrl.username='';remoteUrl.password='';
  const routerType=npmScript?.routerType || 'history';
  const manifest = {schemaVersion:1,appMode:mode,viteMode,routerType,entryPath:routerType==='hash'?'/#/interpreter':'/interpreter',runtimeProfile:`interpreter-${viteMode}${routerType==='hash'?'-hash':''}`,webRepositoryUrl:remoteUrl.toString().replace(/\/$/,''),
    appBranch,appCommit:context.appCommit || git(root,['rev-parse','HEAD']),webBranch:branch||null,webCommit:commit,nodeVersion:process.versions.node,npmVersion,npmScript,
    cacheKey:key,lockfileSha256:hash(fs.readFileSync(path.join(snapshot,'package-lock.json'))),builtAtUtc:new Date().toISOString(),...resource};
  fs.writeFileSync(path.join(dist,'web-build.json'),JSON.stringify(manifest,null,2)+'\n');
  verify(dist,mode);
  if (useCache) timed('cache-publish', () => cache.publishArtifact(dist,cachedArtifact,verify,mode));
  installArtifact(dist, false);
  } finally { if (!useCache) fs.rmSync(working, {recursive:true,force:true}); }
  });
}
module.exports={tree,verify,parse,replaceGenerated};
if(require.main===module) { try { main(parse(process.argv.slice(2))); } catch(error) { console.error(error.message);process.exitCode=1; } }
