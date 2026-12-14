const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { spawn } = require('node:child_process');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '../..');
const pause = ms => new Promise(r => setTimeout(r, ms));
async function main() {
  const profile = fs.mkdtempSync(path.join(root, '.codex_tmp/ui-review-browser-'));
  const browser = spawn('C:/Program Files/Google/Chrome/Application/chrome.exe', [
    '--headless=new', '--no-first-run', '--no-default-browser-check',
    '--remote-debugging-port=0', '--user-data-dir=' + profile, 'about:blank'
  ], { windowsHide: true, stdio: 'ignore' });
  let ws;
  try {
    const portFile = path.join(profile, 'DevToolsActivePort');
    for (let i = 0; i < 100 && !fs.existsSync(portFile); i++) await pause(100);
    assert(fs.existsSync(portFile), 'Chrome did not expose a debugging port');
    const port = fs.readFileSync(portFile, 'utf8').split('\n')[0];
    const tabs = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
    ws = new WebSocket(tabs.find(t => t.type === 'page').webSocketDebuggerUrl);
    await new Promise((resolve, reject) => { ws.onopen = resolve; ws.onerror = reject; });
    let serial = 0;
    const pending = new Map();
    ws.onmessage = event => {
      const value = JSON.parse(event.data);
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
    await call('Page.enable');
    await call('Emulation.setDeviceMetricsOverride', { width: 1440, height: 1080, deviceScaleFactor: 1, mobile: false });
    await call('Page.navigate', { url: pathToFileURL(path.join(__dirname, 'UI元素修改意见表.html')).href });
    for (let i = 0; i < 100; i++) {
      if (await evaluate(`document.querySelectorAll('#refs img').length === 12 && document.querySelectorAll('#rows tr').length === 229`)) break;
      await pause(100);
    }
    const results = await evaluate(`(async()=>{
      const pictures=[...document.querySelectorAll('#refs img')];
      pictures.forEach(p=>p.loading='eager');
      await Promise.all(pictures.map(p=>p.decode()));
      document.querySelector('.ref-card').click();
      const dialogOpened=document.querySelector('dialog').open;
      await document.querySelector('#large-image').decode();
      document.querySelector('#close-image').click();
      document.querySelector('#HUD-07 .ref-jump').click();
      const capacityLinked=document.querySelector('#image-title').textContent.includes('地块容量');
      document.querySelector('#close-image').click();
      const field=document.querySelector('#HUD-07 textarea');
      field.value='浏览器测试：容量文字更大';field.dispatchEvent(new Event('input',{bubbles:true}));
      const exportsWork=markdown().includes('浏览器测试：容量文字更大')&&normalize(packet()).items['HUD-07'].request===field.value;
      field.value='';field.dispatchEvent(new Event('input',{bubbles:true}));
      document.querySelector('details').scrollIntoView();
      return {rows:document.querySelectorAll('#rows tr').length,images:pictures.length,allEmbedded:pictures.every(p=>p.src.startsWith('data:image/png;base64,')&&p.naturalWidth>0),dialogOpened,dialogClosed:!document.querySelector('dialog').open,capacityLinked,exportsWork};
    })()`);
    assert.equal(results.rows, 229);
    assert.equal(results.images, 12);
    for (const key of ['allEmbedded', 'dialogOpened', 'dialogClosed', 'capacityLinked', 'exportsWork']) assert(results[key], key);
    const screenshot = await call('Page.captureScreenshot', { format: 'png' });
    fs.writeFileSync(path.join(root, 'artifacts/game/ui-review-images-check.png'), Buffer.from(screenshot.data, 'base64'));
    console.log(JSON.stringify(results));
    await call('Browser.close').catch(() => {});
  } finally {
    if (ws) ws.close();
    browser.kill();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
