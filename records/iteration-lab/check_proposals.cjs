const fs = require('node:fs'), path = require('node:path');
const {pathToFileURL} = require('node:url');
const {spawn} = require('node:child_process');
const assert = require('node:assert/strict');
const root = path.resolve(__dirname, '..');
const out = path.join(root, 'artifacts/reports');
const pause = ms => new Promise(r => setTimeout(r, ms));
(async () => {
  const profile = fs.mkdtempSync(path.join(__dirname, 'proposal-browser-'));
  const browser = spawn('C:/Program Files/Google/Chrome/Application/chrome.exe', ['--headless=new','--no-first-run','--no-default-browser-check','--remote-debugging-port=0','--user-data-dir='+profile,'about:blank'], {windowsHide:true,stdio:'ignore'});
  let ws;
  try {
    const portFile = path.join(profile,'DevToolsActivePort');
    for(let i=0;i<100&&!fs.existsSync(portFile);i++) await pause(100);
    const port = fs.readFileSync(portFile,'utf8').split('\n')[0];
    const tabs = await (await fetch(`http://127.0.0.1:${port}/json/list`)).json();
    ws = new WebSocket(tabs.find(t=>t.type==='page').webSocketDebuggerUrl);
    await new Promise((resolve,reject)=>{ws.onopen=resolve;ws.onerror=reject;});
    let serial=0; const pending = new Map();
    ws.onmessage = event => {const value=JSON.parse(event.data);if(pending.has(value.id)){const p=pending.get(value.id);pending.delete(value.id);clearTimeout(p.timer);value.error?p.reject(Error(JSON.stringify(value.error))):p.resolve(value.result);}};
    const call=(method,params={})=>new Promise((resolve,reject)=>{const id=++serial;const timer=setTimeout(()=>reject(Error(method+' timeout')),15000);pending.set(id,{resolve,reject,timer});ws.send(JSON.stringify({id,method,params}));});
    const evaluate=async expression=>{const r=await call('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true});if(r.exceptionDetails)throw Error(JSON.stringify(r.exceptionDetails));return r.result.value;};
    async function open(file){await call('Page.navigate',{url:pathToFileURL(file).href});for(let i=0;i<100;i++){if(await evaluate('Boolean(window.__mechanics)'))return;await pause(100);}throw Error('Document failed to load');}
    await call('Page.enable');
    await call('Emulation.setDeviceMetricsOverride',{width:1440,height:1080,deviceScaleFactor:1,mobile:false});
    await open(path.join(out,'全游戏机制修改提议-2026-10-30.html'));
    const result=await evaluate(`(()=>{
      const api=window.__mechanics;
      const all=api.data.every(r=>api.review(r.id).request&&api.review(r.id).acceptance&&api.review(r.id).decision==='未决定');
      const input=document.getElementById('search');input.value='港口';applyFilters();
      const search=[...document.querySelectorAll('#rows tr')].filter(r=>!r.hidden).length;
      input.value='';document.getElementById('filter').value='future';applyFilters();
      const future=[...document.querySelectorAll('#rows tr')].filter(r=>!r.hidden).length;
      document.getElementById('filter').value='all';applyFilters();
      const field=document.querySelector('[data-field=request]');const original=field.value;
      field.value='测试保存 <tag> & 中文';field.dispatchEvent(new Event('input',{bubbles:true}));
      const roundtrip=api.markdown().includes(field.value)&&api.snapshot().reviews[api.data[0].id].request===field.value;
      field.value=original;field.dispatchEvent(new Event('input',{bubbles:true}));
      return {rows:api.data.length,all,search,future,roundtrip,overflow:document.documentElement.scrollWidth>innerWidth,groups:document.getElementById('category').options.length};
    })()`);
    assert.equal(result.rows,95); assert(result.all&&result.roundtrip);assert(result.search>0&&result.search<95);assert.equal(result.future,2);assert(!result.overflow);assert.equal(result.groups,18);
    fs.writeFileSync(path.join(out,'proposal-preview.png'),Buffer.from((await call('Page.captureScreenshot',{format:'png'})).data,'base64'));
    const saved=await evaluate('window.__mechanics.makeHtml()');
    const savedPath=path.join(out,'proposal-roundtrip-check.html');fs.writeFileSync(savedPath,saved);
    await open(savedPath);
    assert.equal(await evaluate('window.__mechanics.data.length'),95);
    assert.equal(await evaluate('document.getElementById("category").options.length'),18);
    assert.equal(await evaluate('document.getElementById("navigation").children.length'),18);
    assert(await evaluate('window.__mechanics.review("01.01").request.includes("新手引导")'));
    await call('Emulation.setDeviceMetricsOverride',{width:390,height:844,deviceScaleFactor:1,mobile:true});
    assert(await evaluate('document.documentElement.scrollWidth<=innerWidth'),'Mobile overflow');
    fs.writeFileSync(path.join(out,'proposal-mobile-preview.png'),Buffer.from((await call('Page.captureScreenshot',{format:'png'})).data,'base64'));
    console.log(JSON.stringify(result));
    await call('Browser.close').catch(()=>{});
  } finally {if(ws)ws.close();browser.kill();}
})().catch(error=>{console.error(error);process.exitCode=1;});
