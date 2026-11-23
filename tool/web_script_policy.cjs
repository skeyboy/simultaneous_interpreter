const crypto = require('node:crypto');

// CI accepts script names, never shell fragments. Only reviewed, finite Vite
// builds with explicit history/hash router settings are supported.
function resolveScript(config, packageJson, name) {
  if (!/^[a-zA-Z0-9][a-zA-Z0-9:_-]{0,79}$/.test(name || '')) throw Error('Invalid npm script name');
  const policy = config.npmScripts?.[name];
  if (!policy || !/^[a-zA-Z0-9_-]+$/.test(policy.viteMode)) throw Error(`Unsupported npm script: ${name}`);
  const command = packageJson.scripts?.[name];
  const hashRouter = policy.routerType === 'hash';
  const expected = hashRouter ? `VITE_ROUTER_TYPE=hash vite build --mode ${policy.viteMode} && node scripts/zip-dist.js` : `vite build --mode ${policy.viteMode}`;
  const normalized = typeof command === 'string' ? command.trim().replace(/\s+/g, ' ') : '';
  const withConsole = hashRouter && normalized === `VITE_ROUTER_TYPE=hash VITE_SHOW_CONSOLE=true vite build --mode ${policy.viteMode} && node scripts/zip-dist.js`;
  if (normalized !== expected && !withConsole) {
    throw Error(`Script ${name} must be the reviewed command: ${expected}`);
  }
  if (packageJson.scripts?.[`pre${name}`] || packageJson.scripts?.[`post${name}`]) {
    throw Error(`Unreviewed pre/post hook for npm script: ${name}`);
  }
  return {name, command, viteMode: policy.viteMode, sha256: crypto.createHash('sha256').update(command).digest('hex'),
    ...(hashRouter ? {routerType:'hash',showConsole:withConsole,postBuild:'scripts/zip-dist.js'} : {})};
}
function listScripts(config, packageJson) {
  return Object.keys(config.npmScripts || {}).flatMap(name => {
    try { return [resolveScript(config, packageJson, name)]; } catch { return []; }
  });
}
function runtimeCommand(script) {
  return `vite build --mode ${script.viteMode}${script.postBuild ? ' && node scripts/zip-dist.js' : ''}`;
}
module.exports = {resolveScript, listScripts, runtimeCommand};
