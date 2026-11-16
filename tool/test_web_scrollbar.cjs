// Real Chromium cascade regression, using Edge's headless DevTools endpoint.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const {spawn} = require('node:child_process');
const source = fs.readFileSync('modules/webview/lib/src/web_background_script.dart', 'utf8')
  .match(/const webBackgroundScript = r'''([\s\S]*?)''';/)[1];
const profile = fs.mkdtempSync(path.join(os.tmpdir(), 'interpreter-scrollbar-'));
const edge = process.env.EDGE_EXECUTABLE || 'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
const browser = spawn(edge, ['--headless=new', '--disable-gpu', '--no-first-run',
  '--remote-debugging-port=0', `--user-data-dir=${profile}`, 'about:blank'], {windowsHide: true});
let socket;
const timeout = setTimeout(() => { browser.kill(); process.exitCode = 1; }, 30000);
(async () => {
  const endpoint = await new Promise((resolve, reject) => {
    let stderr = '';
    browser.on('error', reject);
    browser.on('exit', code => reject(new Error(`Edge exited: ${code}`)));
    browser.stderr.on('data', chunk => {
      stderr += chunk;
      const match = stderr.match(/DevTools listening on (ws:\/\/[^\s]+)/);
      if (match) resolve(match[1]);
    });
  });
  socket = new WebSocket(endpoint);
  await new Promise((resolve, reject) => {
    socket.addEventListener('open', resolve, {once: true});
    socket.addEventListener('error', reject, {once: true});
  });
  let sequence = 0;
  const pending = new Map();
  socket.addEventListener('message', event => {
    const reply = JSON.parse(event.data);
    const task = pending.get(reply.id);
    if (!task) return;
    pending.delete(reply.id);
    if (reply.error) task.reject(new Error(JSON.stringify(reply.error)));
    else task.resolve(reply.result);
  });
  const command = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
    const id = ++sequence;
    pending.set(id, {resolve, reject});
    socket.send(JSON.stringify({id, method, params, sessionId}));
  });
  const {targetId} = await command('Target.createTarget', {url: 'about:blank'});
  const {sessionId} = await command('Target.attachToTarget', {targetId, flatten: true});
  const send = (method, params) => command(method, params, sessionId);
  const evaluate = async expression => {
    const reply = await send('Runtime.evaluate', {expression, returnByValue: true, awaitPromise: true});
    if (reply.exceptionDetails) throw new Error(JSON.stringify(reply.exceptionDetails));
    return reply.result.value;
  };
  await send('Page.enable');
  await send('Page.addScriptToEvaluateOnNewDocument', {source});
  const html = `<style>body{background:#1b1d29;margin:0}.panel{overflow:auto;width:200px;height:120px;background:#313338}
    .content{width:400px;height:500px}.hidden{scrollbar-width:none}
    .legacy-hidden::-webkit-scrollbar{display:none}
    @media(min-width:768px){::-webkit-scrollbar{width:4px}::-webkit-scrollbar-thumb{background:#999}}
    </style><div class="panel"><div class="content"></div></div><div class="panel hidden"><div class="content"></div></div><div class="panel legacy-hidden"><div class="content"></div></div>`;
  await send('Page.navigate', {url: 'data:text/html,' + encodeURIComponent(html)});
  // Readiness includes document-start injection and its DOMContentLoaded observer.
  await evaluate(`new Promise(resolve => {
    function ready(){ if(document.readyState === 'complete') requestAnimationFrame(()=>resolve(true)); else setTimeout(ready,10); } ready();
  })`);
  const snapshot = () => evaluate(`(() => {
    const panel = document.querySelector('.panel');
    return {root:getComputedStyle(document.documentElement).scrollbarColor,
      nested:getComputedStyle(panel).scrollbarColor, hidden:getComputedStyle(document.querySelector('.hidden')).scrollbarWidth,
      thumb:getComputedStyle(panel,'::-webkit-scrollbar-thumb').backgroundColor,
      track:getComputedStyle(panel,'::-webkit-scrollbar-track').backgroundColor,
      corner:getComputedStyle(panel,'::-webkit-scrollbar-corner').backgroundColor,
      legacyHiddenWidth:document.querySelector('.legacy-hidden').clientWidth,
      scheme:getComputedStyle(panel).colorScheme, width:panel.clientWidth,
      canScroll:panel.scrollHeight>panel.clientHeight&&panel.scrollWidth>panel.clientWidth};
  })()`);
  for (const width of [560, 1000]) {
    await send('Emulation.setDeviceMetricsOverride', {width, height:700, deviceScaleFactor:1, mobile:false});
    let state = await snapshot();
    assert.equal(state.nested, 'auto');
    assert.equal(state.thumb, 'rgb(156, 163, 175)');
    assert.equal(state.track, 'rgba(0, 0, 0, 0)');
    assert.equal(state.corner, 'rgba(0, 0, 0, 0)');
    assert.equal(state.legacyHiddenWidth, 200);
    assert.equal(state.root, state.nested);
    assert.equal(state.hidden, 'none');
    assert.equal(state.scheme, 'dark');
    assert.equal(state.canScroll, true);
  }
  await evaluate(`document.head.appendChild(Object.assign(document.createElement('style'),{textContent:'.panel{scrollbar-color:#999 white}'}));
    document.body.style.backgroundColor='white'; new Promise(resolve=>requestAnimationFrame(()=>resolve(true)))`);
  let state = await snapshot();
  assert.equal(state.nested, 'auto');
  assert.equal(state.thumb, 'rgb(100, 116, 139)');
  assert.equal(state.scheme, 'light');
  await send('Emulation.setEmulatedMedia', {features:[{name:'forced-colors',value:'active'}]});
  state = await snapshot();
  assert.equal(state.nested, 'auto', 'High contrast must use system scrollbar colors');
  console.log('Edge scrollbar passed: narrow/wide, root/nested, late CSS, dark/light, hidden bars, forced colors and overflow');
})().catch(error => { console.error(error); process.exitCode = 1; }).finally(() => {
  clearTimeout(timeout);
  socket?.close();
  browser.kill();
  // Chromium can retain file locks briefly; leave only this disposable test profile.
});
