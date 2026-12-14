// Run with Playwright available via NODE_PATH.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
(async()=>{
 const root=process.cwd(),out=path.join(root,'artifacts/current-review-check');
 await fs.mkdir(out,{recursive:true});
 const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_PATH||'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'});
 try{
 const page=await browser.newPage({viewport:{width:1500,height:1000},acceptDownloads:true});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(pathToFileURL(path.join(root,'docs/guides/design/当前游戏机制审阅表-2026-11-11.html')).href);
 assert.equal(await page.locator('#rows tr').count(),111);
 assert.equal(await page.locator('[contenteditable]').count(),0);
 const original=await page.locator('#FG-001 > td').first().innerText();
 const note='改为分层突破\n<script>alert(1)</script> & 保留进度';
 await page.locator('#note-FG-001').fill(note);
 await page.locator('#FG-001 [data-field=decision]').selectOption('修改');
 await page.locator('#FG-001 [data-field=priority]').selectOption('优先');
 await page.locator('#FG-001 summary').click();
 await page.locator('#accept-FG-001').fill('重新进入时保留缺口');
 await page.locator('#general').fill('新增意见测试');
 await page.reload();
 assert.equal(await page.locator('#note-FG-001').inputValue(),note);
 assert.equal(await page.locator('#general').inputValue(),'新增意见测试');
 assert.equal(await page.locator('#FG-001 > td').first().innerText(),original);
 await page.locator('#filter').selectOption('filled');
 assert.equal(await page.locator('#rows tr:visible').count(),1);
 await page.screenshot({path:path.join(out,'review-desktop.png')});
 async function download(button,name){const ready=page.waitForEvent('download');await page.locator(button).click();const file=await ready,target=path.join(out,name);await file.saveAs(target);assert.equal(await file.failure(),null);return target;}
 const json=await download('#saveJson','review.json');
 const packet=JSON.parse(await fs.readFile(json,'utf8'));
 assert.equal(packet.catalog.kind,'current-mechanics-review-v1');
 assert.equal(packet.reviews['FG-001'].request,note);
 const md=await download('#saveMd','review.md');assert((await fs.readFile(md,'utf8')).includes(note));
 const saved=await download('#saveHtml','review-saved.html');
 await page.goto(pathToFileURL(saved).href);
 assert.equal(await page.locator('#rows tr:visible').count(),111);
 assert.equal(await page.locator('#note-FG-001').inputValue(),note);
 assert.equal(await page.locator('#FG-001 [data-field=priority]').inputValue(),'优先');
 assert.equal(await page.locator('#accept-FG-001').inputValue(),'重新进入时保留缺口');
 assert.equal(await page.locator('#general').inputValue(),'新增意见测试');
 await page.locator('#note-FG-001').fill('保存后继续修改');
 await page.locator('#jsonFile').setInputFiles(json);
 assert.equal(await page.locator('#note-FG-001').inputValue(),'保存后继续修改');
 assert.match(await page.locator('#toast').innerText(),/冲突/);
 await page.setViewportSize({width:390,height:844});
 assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
 await page.screenshot({path:path.join(out,'review-mobile.png')});
 await page.emulateMedia({media:'print'});
 assert.equal(await page.locator('#FG-001 .print-review').isVisible(),true);
 assert.equal(await page.locator('#note-FG-001').isVisible(),false);
 assert.deepEqual(errors,[]);
 console.log('PASS: separate review fields, draft restore, filters, HTML/JSON/Markdown export, reopen, import conflicts, mobile, print.');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
