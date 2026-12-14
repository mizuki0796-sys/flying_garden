const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {chromium} = require('C:/Users/USER/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
(async()=>{
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
  try {
    const page=await browser.newPage({viewport:{width:1560,height:1050},deviceScaleFactor:1});
    const ids=['a1','a2','a3','a4','a5','a6'];
    const captions=['上绳 · 白花红菇','下双绳 · 黄花黄菇','中绳 · 白花褐菇','双绳 · 黄花红菇','上绳 · 白花黄菇','斜绳 · 粉花褐菇'];
    const panels=ids.map((id,i)=>`<section><img alt="${id}" src="data:image/png;base64,${fs.readFileSync(path.join(__dirname,id+'.png')).toString('base64')}"><div><strong>${id}</strong> · ${captions[i]}</div></section>`).join('');
    await page.setContent(`<style>body{margin:0;background:#eaf2ed;color:#203742;font-family:'Microsoft YaHei',sans-serif}h1{font-size:30px;font-weight:500;margin:24px 42px 8px}p{margin:0 42px;font-size:18px}main{padding:14px 30px;display:grid;grid-template-columns:repeat(3,1fr);gap:14px}section{text-align:center}img{width:480px;height:384px;object-fit:contain;image-rendering:pixelated}section div{font-size:24px;margin:6px 0 16px}strong{font-size:30px;font-weight:500}</style><h1>4 号原木墙块 / 绳结与岁月痕迹</h1><p>绑绳 · 小花 · 蘑菇 · 局部腐朽磨损 / a1—a6 旧化候选，尚未采用</p><main>${panels}</main>`);
    await page.locator('img').evaluateAll(imgs=>Promise.all(imgs.map(im=>im.decode())));
    assert.equal(await page.locator('img').count(),6);
    await page.screenshot({path:path.join(__dirname,'overview.png'),fullPage:true});
    console.log('Six labeled variants rendered in a1–a6 order.');
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});

