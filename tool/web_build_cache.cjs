// Local, content-addressed caches. Never clean or reset the user's checkout.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
function digest(value) {
  return crypto.createHash('sha256').update(typeof value === 'string' || Buffer.isBuffer(value) ? value : JSON.stringify(value)).digest('hex');
}
function environmentIdentity(env = process.env) {
  // Vite config and installation scripts can read arbitrary environment variables.
  // Persist only the digest, never their values (which can contain credentials).
  // Codex assigns a new tracing ID to each terminal tool call. It is launcher
  // bookkeeping, not a build input; including it defeats reuse across shells.
  return digest(Object.keys(env).filter(key => key !== 'CODEX_TOOL_CALL_ID').sort().map(key => [key, env[key]]));
}
function withCacheLock(directory, action) {
  fs.mkdirSync(directory, {recursive:true});
  const file = path.join(directory, 'cache.lock');
  let handle;
  for (let attempt = 0; attempt < 2; attempt++) {
    try { handle = fs.openSync(file, 'wx'); break; }
    catch (error) {
      if (error.code !== 'EEXIST') throw error;
      let owner;
      try { owner = JSON.parse(fs.readFileSync(file, 'utf8')); }
      catch (_) { throw new Error(`Incomplete cache lock: ${file}. Check running builds before removing it.`); }
      try { process.kill(owner.pid, 0); }
      catch (probe) {
        if (probe.code === 'ESRCH') { fs.unlinkSync(file); continue; }
      }
      throw new Error(`Web cache is busy (PID ${owner.pid}): ${directory}`);
    }
  }
  if (handle === undefined) throw new Error('Cannot acquire Web cache lock');
  fs.writeFileSync(handle, JSON.stringify({pid:process.pid}));
  try { return action(); }
  finally { fs.closeSync(handle); fs.unlinkSync(file); }
}
function readArtifact(directory, mode, key, verify) {
  if (!fs.existsSync(directory)) return null;
  try {
    const manifest = verify(directory, mode);
    if (manifest.cacheKey !== key) throw new Error('Cache key mismatch');
    return manifest;
  } catch (error) {
    console.warn(`Web cache rejected: ${error.message}`);
    return null;
  }
}
function publishArtifact(source, destination, verify, mode) {
  const pending = `${destination}.pending-${crypto.randomUUID()}`;
  fs.mkdirSync(path.dirname(destination), {recursive:true});
  try {
    fs.cpSync(source, pending, {recursive:true});
    verify(pending, mode);
    // All mutations run under the cache lock. Quarantine invalid entries so
    // interrupted or corrupt builds are never mistaken for successful output.
    if (fs.existsSync(destination)) fs.renameSync(destination, `${destination}.invalid-${crypto.randomUUID()}`);
    fs.renameSync(pending, destination);
  } finally { fs.rmSync(pending, {recursive:true, force:true}); }
}
module.exports = {digest, environmentIdentity, withCacheLock, readArtifact, publishArtifact};
