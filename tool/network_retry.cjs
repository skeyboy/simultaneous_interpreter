// Only transport failures are retryable; authorization, refs and local errors fail once.
function isTransientNetworkFailure(result) {
  const message=`${result.stderr||''} ${result.stdout||''} ${result.error?.message||''}`;
  if(/authentication|permission denied|access denied|repository not found|couldn.t find remote ref|not a git repository|certificate|SSL peer|HTTP[^\n]*(?:400|401|403|404)\b/i.test(message))return false;
  return result.error?.code==='ETIMEDOUT' || /connection (?:reset|timed out|closed)|could not resolve host|couldn.t resolve host|failed to connect|recv failure|send failure|remote end hung up|early EOF|HTTP[^\n]*(?:408|429|500|502|503|504)\b|curl (?:18|28|52|55|56)\b/i.test(message);
}
function runWithNetworkRetry(action,{attempts=3,log=console.warn,wait=ms=>Atomics.wait(new Int32Array(new SharedArrayBuffer(4)),0,0,ms)}={}) {
  let result;
  for(let attempt=1;attempt<=attempts;attempt++) {
    result=action();
    if(result.status===0||attempt===attempts||!isTransientNetworkFailure(result))return result;
    log(`Transient network failure; retry ${attempt}/${attempts-1} after ${attempt}s`);
    wait(attempt*1000);
  }
  return result;
}
module.exports={isTransientNetworkFailure,runWithNetworkRetry};
