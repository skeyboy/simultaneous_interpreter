const crypto = require('node:crypto');

// CI accepts script names, never shell fragments. Only reviewed, finite Vite
// builds using the desktop history router are supported by this adapter.
function resolveScript(config, packageJson, name) {
  if (!/^[a-zA-Z0-9][a-zA-Z0-9:_-]{0,79}$/.test(name || '')) throw Error('Invalid npm script name');
  const policy = config.npmScripts?.[name];
  if (!policy || !/^[a-zA-Z0-9_-]+$/.test(policy.viteMode)) throw Error(`Unsupported npm script: ${name}`);
  const command = packageJson.scripts?.[name];
  const expected = `vite build --mode ${policy.viteMode}`;
  if (typeof command !== 'string' || command.trim().replace(/\s+/g, ' ') !== expected) {
    throw Error(`Script ${name} must be the reviewed command: ${expected}`);
  }
  if (packageJson.scripts?.[`pre${name}`] || packageJson.scripts?.[`post${name}`]) {
    throw Error(`Unreviewed pre/post hook for npm script: ${name}`);
  }
  return {name, command, viteMode: policy.viteMode, sha256: crypto.createHash('sha256').update(command).digest('hex')};
}
function listScripts(config, packageJson) {
  return Object.keys(config.npmScripts || {}).flatMap(name => {
    try { return [resolveScript(config, packageJson, name)]; } catch { return []; }
  });
}
module.exports = {resolveScript, listScripts};
