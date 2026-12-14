const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { spawn } = require('node:child_process');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const pause = ms => new Promise(r => setTimeout(r, ms));
async function main() {
  const profile = fs.mkdtempSync(path.join(root, '.codex_tmp/combat-review-browser-'));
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

    const out = path.join(root, 'artifacts/combat-review');
    fs.mkdirSync(out, {recursive:true});
    const file = path.join(root, 'docs/guides/design/登岛作战设计审阅表-2026-11-04.html');
    const load = async filePath => {
      await call('Page.navigate', {url:pathToFileURL(filePath).href});
      for(let i=0;i<100;i++){
        if(await evaluate('!!window.__mechanics && document.readyState === "complete"')) return;
        await pause(100);
      }
      throw Error('Page did not initialize');
    };
    await call('Page.enable');
    await call('Emulation.setDeviceMetricsOverride', {width:1440,height:1080,deviceScaleFactor:1,mobile:false});
    await load(file);
    assert.equal(await evaluate('window.__mechanics.data.length'),66);
    assert.equal(await evaluate('document.querySelectorAll("#rows tr").length'),66);
    assert.equal(await evaluate('document.querySelectorAll("#category option").length'),12);
    await call('Page.captureScreenshot').then(x=>fs.writeFileSync(path.join(out,'desktop.png'),Buffer.from(x.data,'base64')));
    assert.equal(await evaluate(`document.querySelector('#filter').value='open';document.querySelector('#filter').dispatchEvent(new Event('change'));document.querySelectorAll('#rows tr:not([hidden])').length`),24);
    assert.equal(await evaluate(`document.querySelector('#filter').value='confirmed';document.querySelector('#filter').dispatchEvent(new Event('change'));document.querySelectorAll('#rows tr:not([hidden])').length`),16);
    assert.equal(await evaluate(`document.querySelector('#filter').value='proposed';document.querySelector('#filter').dispatchEvent(new Event('change'));document.querySelectorAll('#rows tr:not([hidden])').length`),26);
    const note='测试：炮兵改成 25 秒；<script>不可执行</script> & 中文换行\n第二行';
    await evaluate(`document.querySelector('#clearFilters').click();let f=document.querySelector('#note-WAR-32');f.value=${JSON.stringify(note)};f.dispatchEvent(new Event('input',{bubbles:true}));`);
    assert.equal(await evaluate('window.__mechanics.review("WAR-32").request'),note);
    assert((await evaluate('window.__mechanics.markdown()')).includes(note));
    const packet = await evaluate('({...window.__mechanics.snapshot(),catalog:JSON.parse(document.querySelector("#catalog").textContent)})');
    assert.equal(await evaluate(`window.__mechanics.importPacket(${JSON.stringify(packet)}).conflicts`),0);
    assert(await evaluate(`(()=>{try{window.__mechanics.importPacket({schema:1,auditDate:'2026-11-04',reviews:{}});return false;}catch{return true;}})()`));
    await call('Page.reload');
    await pause(400);
    assert.equal(await evaluate('document.querySelector("#note-WAR-32").value'),note);
    const saved=await evaluate('window.__mechanics.makeHtml()');
    const savedPath=path.join(root,'.codex_tmp/combat-review-filled-test.html');
    fs.writeFileSync(savedPath,saved);
    await load(savedPath);
    assert.equal(await evaluate('document.querySelector("#note-WAR-32").value'),note);
    assert.equal(await evaluate('document.querySelectorAll("#category option").length'),12);
    assert.equal(await evaluate('document.querySelectorAll("#navigation button").length'),12);
    const downloads=path.join(root,'.codex_tmp/combat-review-downloads');
    fs.mkdirSync(downloads,{recursive:true});
    await call('Browser.setDownloadBehavior',{behavior:'allow',downloadPath:downloads});
    await evaluate('document.querySelector("#saveHtml").click()');
    for(let i=0;i<100&&!fs.readdirSync(downloads).some(n=>n.endsWith('.html'));i++) await pause(100);
    const downloaded=fs.readdirSync(downloads).find(n=>n.endsWith('.html'));
    assert(downloaded,'HTML download succeeded');
    assert(fs.readFileSync(path.join(downloads,downloaded),'utf8').includes('25 秒'));
    await call('Emulation.setDeviceMetricsOverride', {width:390,height:844,deviceScaleFactor:1,mobile:true});
    await load(file);
    assert(await evaluate('document.documentElement.scrollWidth <= innerWidth'));
    await call('Page.captureScreenshot').then(x=>fs.writeFileSync(path.join(out,'mobile.png'),Buffer.from(x.data,'base64')));
    await call('Emulation.setDeviceMetricsOverride', {width:1440,height:1080,deviceScaleFactor:1,mobile:false});
    await evaluate(`document.querySelector('#category').value='06 炮击与弹药';document.querySelector('#category').dispatchEvent(new Event('change'));window.scrollTo(0,300);`);
    await call('Page.captureScreenshot').then(x=>fs.writeFileSync(path.join(out,'artillery.png'),Buffer.from(x.data,'base64')));
    const report={rows:66,confirmed:16,proposed:26,open:24,passed:['filters','local draft reload','HTML export/reopen','no duplicate navigation','JSON import validation','Markdown notes','actual HTML download','mobile width'],screenshots:['desktop.png','mobile.png','artillery.png']};
    fs.writeFileSync(path.join(out,'validation.json'),JSON.stringify(report,null,2));
    console.log(JSON.stringify(report));
  } finally {
    if(ws) ws.close();
    browser.kill();
  }
}
main().catch(error=>{console.error(error);process.exitCode=1;});
