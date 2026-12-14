const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { spawn } = require('node:child_process');
const assert = require('node:assert/strict');
const crypto = require('node:crypto');
const root = path.resolve(__dirname, '../..');
const target = path.join(__dirname, '现有机制修改表-2026-10-26.html');
const pause = ms => new Promise(resolve => setTimeout(resolve, ms));

async function main() {
  const source = fs.readFileSync(target, 'utf8');
  const catalog = JSON.parse(source.match(/id="catalog">([\s\S]*?)<\/script>/)[1]);
  assert.equal(catalog.rows.length, 134);
  assert.equal(new Set(catalog.rows.map(r => r.id)).size, catalog.rows.length);
  assert.equal(catalog.rows.filter(r => r.group.startsWith('科技树')).length, 17);
  for (const [file, hash] of Object.entries(catalog.sourceHashes)) {
    assert.equal(crypto.createHash('sha256').update(fs.readFileSync(path.join(root, file))).digest('hex'), hash, file);
  }
  for (const row of catalog.rows) {
    assert(row.sources.length > 0, row.id);
    for (const ref of row.sources) {
      const lines = fs.readFileSync(path.join(root, ref.path), 'utf8').split(/\r?\n/);
      assert(lines[ref.line - 1].includes(ref.symbol), row.id + ': ' + ref.symbol);
    }
  }
  const inline = [...source.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(m => m[1]);
  inline.forEach(script => new Function(script));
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
        try { if (await evaluate('Boolean(window.__mechanics && document.readyState === "complete")')) return; } catch {}
        await pause(100);
      }
      throw Error('Page failed to initialize: ' + file);
    }
    await call('Page.enable');
    await call('Runtime.enable');
    await call('Browser.setDownloadBehavior', { behavior: 'allow', downloadPath: downloads });
    await call('Emulation.setDeviceMetricsOverride', { width: 1440, height: 1050, deviceScaleFactor: 1, mobile: false });
    await navigate(target);
    assert.equal(await evaluate('document.querySelectorAll("#rows tr").length'), 134);
    const artifacts = path.join(root, 'artifacts/game');
    fs.mkdirSync(artifacts, { recursive: true });
    async function screenshot(name) {
      const shot = await call('Page.captureScreenshot', { format: 'png' });
      fs.writeFileSync(path.join(artifacts, name), Buffer.from(shot.data, 'base64'));
    }
    await screenshot('mechanics-review-desktop.png');
    const input = '将开局金币改为 120；保留换行\n特殊字符：<script>window.BAD=1</script> & "引号" | 表格';
    const result = await evaluate(`(() => {
      const first = document.getElementById('request-01.01');
      first.value = ${JSON.stringify(input)};first.dispatchEvent(new Event('input',{bubbles:true}));
      const second = document.getElementById('request-13.02');second.value='动力工程 I 改为 20 金';second.dispatchEvent(new Event('input',{bubbles:true}));
      const priority=document.getElementById('rule-01.01').querySelector('[data-field="priority"]');priority.value='优先';priority.dispatchEvent(new Event('change',{bubbles:true}));
      const acceptance=document.getElementById('acceptance-01.01');acceptance.value='新开游戏时显示新金币';acceptance.dispatchEvent(new Event('input',{bubbles:true}));
      const general=document.getElementById('general');general.value='新增土豆作物，成熟 60 秒';general.dispatchEvent(new Event('input',{bubbles:true}));
      const category=document.getElementById('category');category.value='开局与进程';category.dispatchEvent(new Event('change'));
      document.getElementById('saveJson').click();
      document.getElementById('saveMd').click();
      document.getElementById('saveHtml').click();
      return {snapshot:window.__mechanics.snapshot(),markdown:window.__mechanics.markdown(),visible:[...document.querySelectorAll('#rows tr')].filter(r=>!r.hidden).length};
    })()`);
    assert.equal(result.visible, 5);
    assert.equal(result.snapshot.reviews['01.01'].request, input);
    assert(result.markdown.includes('13.02') && result.markdown.includes('新增土豆'));
    for (let i = 0; i < 100 && fs.readdirSync(downloads).filter(n => /\.(html|json|md)$/.test(n)).length < 3; i++) await pause(100);
    const savedFile = path.join(downloads, fs.readdirSync(downloads).find(n => n.endsWith('.html')));
    const jsonFile = path.join(downloads, fs.readdirSync(downloads).find(n => n.endsWith('.json')));
    const packet = JSON.parse(fs.readFileSync(jsonFile, 'utf8'));
    assert.equal(packet.reviews['01.01'].request, input);
    assert.equal(packet.catalog.rows.length, 134);
    await navigate(savedFile);
    const restored = await evaluate(`({value:document.getElementById('request-01.01').value,second:document.getElementById('request-13.02').value,visible:[...document.querySelectorAll('#rows tr')].filter(r=>!r.hidden).length,unsafe:Boolean(window.BAD),general:document.getElementById('general').value,documentId:window.__mechanics.snapshot().documentId})`);
    assert.equal(restored.value, input);
    assert.equal(restored.visible, 134);
    assert.equal(restored.unsafe, false);
    assert.equal(restored.second, '动力工程 I 改为 20 金');
    assert.equal(restored.general, result.snapshot.general);
    assert.notEqual(restored.documentId, 'base-2026-10-26');
    const roundtrip = await evaluate(`(() => {
      const field=document.getElementById('request-02.01');field.value='逻辑格统一';field.dispatchEvent(new Event('input',{bubbles:true}));
      const imported=window.__mechanics.importPacket({schema:1,auditDate:'2026-10-26',reviews:{'01.01':{request:'不得覆盖现有内容'},'03.01':{request:'水稻 50 秒'}}});
      let rejected=false;try{window.__mechanics.importPacket({schema:99,reviews:{}})}catch{rejected=true}
      const f=document.getElementById('filter');f.value='filled';f.dispatchEvent(new Event('change'));
      return {imported,rejected,visible:[...document.querySelectorAll('#rows tr')].filter(r=>!r.hidden).length,retained:window.__mechanics.review('01.01').request};
    })()`);
    assert.equal(roundtrip.imported.conflicts, 1);
    assert.equal(roundtrip.imported.imported, 1);
    assert.equal(roundtrip.visible, 4);
    assert.equal(roundtrip.retained, input);
    assert.equal(roundtrip.rejected, true);
    await call('Page.reload');
    await pause(500);
    assert.equal(await evaluate('document.getElementById("request-02.01").value'), '逻辑格统一');
    await call('Emulation.setDeviceMetricsOverride', { width: 390, height: 844, deviceScaleFactor: 1, mobile: true });
    await evaluate('window.scrollTo(0,0)');
    await pause(200);
    assert(await evaluate('document.documentElement.scrollWidth <= window.innerWidth + 1'), 'mobile overflow');
    await screenshot('mechanics-review-mobile.png');
    await evaluate(`document.getElementById('category').value='科技树（全部 16 项）';document.getElementById('category').dispatchEvent(new Event('change'));document.getElementById('rows').scrollIntoView();`);
    await call('Emulation.setDeviceMetricsOverride', { width: 1440, height: 1050, deviceScaleFactor: 1, mobile: false });
    await pause(200);
    await screenshot('mechanics-review-technology.png');
    assert.equal(errors.length, 0, JSON.stringify(errors));
    console.log(JSON.stringify({rows:134,groups:new Set(catalog.rows.map(r=>r.group)).size,sourceAnchors:'verified',downloads:3,htmlRoundtrip:true,localDraft:true,jsonMerge:true,mobileOverflow:false,runtimeErrors:errors.length}));
    await call('Browser.close').catch(() => {});
  } finally {
    if (ws) ws.close();
    browser.kill();
  }
}
main().catch(error => { console.error(error); process.exitCode = 1; });
