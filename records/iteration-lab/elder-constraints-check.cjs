const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { spawn } = require('node:child_process');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const root = process.cwd(), target=path.resolve('docs/guides/design/爷爷机制言行约束表.html');
const pause = ms => new Promise(r=>setTimeout(r,ms));
async function main(){
  const profile = fs.mkdtempSync(path.join(root, '.codex_tmp/mechanics-review-browser-'));
  const downloads = path.join(profile, 'downloads');
  fs.mkdirSync(downloads);
  const browser = spawn('C:/Program Files/Google/Chrome/Application/chrome.exe', [
    '--headless=new', '--no-first-run', '--no-default-browser-check',
    '--remote-debugging-port=0', '--user-data-dir=' + profile, 'about:blank'
  ], { windowsHide: true, stdio: ['ignore', 'ignore', 'pipe'] });
  let browserError = '';
  browser.stderr.on('data', chunk => { browserError += chunk.toString(); });
  browser.on('error', error => { browserError += error.message; });
  let ws;
  const errors = [];
  try {
    const portFile = path.join(profile, 'DevToolsActivePort');
    for (let i = 0; i < 120 && !fs.existsSync(portFile); i++) await pause(100);
    assert(fs.existsSync(portFile), 'Chrome did not expose a debugging port: ' + browserError);
    const port = fs.readFileSync(portFile, 'utf8').split('\n')[0];
    const tabs = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
    ws = new WebSocket(tabs.find(t => t.type === 'page').webSocketDebuggerUrl);
    await new Promise((resolve, reject) => { ws.onopen = resolve; ws.onerror = reject; });
    let serial = 0;
    const pending = new Map();
    ws.onmessage = event => {
      const value = JSON.parse(event.data);
      if (value.method === 'Runtime.exceptionThrown') errors.push(value.params.exceptionDetails);
      if (value.id && pending.has(value.id)) {
        const entry = pending.get(value.id); pending.delete(value.id); clearTimeout(entry.timer);
        if (value.error) entry.reject(Error(JSON.stringify(value.error))); else entry.resolve(value.result);
      }
    };
    const call = (method, params = {}) => new Promise((resolve, reject) => {
      const id = ++serial;
      const timer = setTimeout(() => { pending.delete(id); reject(Error('Timed out: ' + method)); }, 15000);
      pending.set(id, { resolve, reject, timer }); ws.send(JSON.stringify({ id, method, params }));
    });
    const evaluate = async expression => {
      const result = await call('Runtime.evaluate', { expression, awaitPromise: true, returnByValue: true });
      if (result.exceptionDetails) throw Error(JSON.stringify(result.exceptionDetails));
      return result.result.value;
    };
    async function navigate(file) {
      await call('Page.navigate', { url: pathToFileURL(file).href });
      for (let i = 0; i < 100; i++) {
        try { if (await evaluate('Boolean(document.querySelectorAll("#rows tr").length === 112 && document.readyState === "complete")')) return; } catch {}
        await pause(100);
      }
      throw Error('Page failed to initialize: ' + file);
    }
    await call('Page.enable');
    await call('Runtime.enable');
    await call('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: downloads });

    await navigate(target);
    const value = '作者原话 <'+'/script> & 第二行\n继续填写';
    const row = 'textarea[data-field="FG-058-words"]';
    await evaluate(`for(const sel of ['#general',${JSON.stringify(row)}]) { const f=document.querySelector(sel); f.value=${JSON.stringify(value)}; f.dispatchEvent(new Event('input',{bubbles:true})); } byId('search').value='合金墙'; filter();`);
    assert(await evaluate('byId("rows").querySelectorAll("tr:not([hidden])").length < 112'));
    await navigate(target);
    assert.equal(await evaluate('byId("general").value'),value);
    await evaluate("byId('group').value='天气与灾害';filter();byId('save').click()");
    const file=path.join(downloads,'爷爷机制言行约束表-已填写.html');
    for(let i=0;i<100&&!fs.existsSync(file);i++)await pause(100);
    await navigate(file);
    assert.equal(await evaluate('byId("general").value'),value);
    assert.equal(await evaluate('document.querySelector('+JSON.stringify(row)+').value'),value);
    assert.equal(await evaluate('byId("rows").querySelectorAll("tr:not([hidden])").length'),112);
    assert.equal(errors.length,0);
    console.log('PASS: 112 topics; search, autosave and HTML export/reopen including hidden rows and markup.');
  } finally { ws?.close(); browser.kill(); }
}
main().catch(e=>{console.error(e);process.exitCode=1;});
