// Run with Playwright available via NODE_PATH.
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs/promises');
const path=require('node:path');
const {pathToFileURL}=require('node:url');
(async()=>{
 const root=path.resolve(__dirname,'../..'),out=path.join(root,'artifacts/wall-review-editor');
 await fs.mkdir(out,{recursive:true});
 const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_PATH||'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'});
 try{
 const page=await browser.newPage({viewport:{width:1500,height:1000},acceptDownloads:true});
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(pathToFileURL(path.join(root,'docs/guides/design/厚墙突破玩法整理-2026-11-06.html')).href);
 assert.equal(await page.locator('#rows tr').count(),36);
 assert.equal(await page.locator('[contenteditable]').count(),0);
 const original=await page.locator('#WALL-01 > td').first().innerText();
 const note='改为分层突破\n<script>alert(1)</script> & 保留进度';
 await page.locator('#note-WALL-01').fill(note);
 await page.locator('#WALL-01 [data-field=decision]').selectOption('修改');
 await page.locator('#WALL-01 [data-field=priority]').selectOption('优先');
 await page.locator('#WALL-01 summary').click();
 await page.locator('#accept-WALL-01').fill('重新进入时保留缺口');
 await page.locator('#general').fill('新增意见测试');
 await page.reload();
 assert.equal(await page.locator('#note-WALL-01').inputValue(),note);
 assert.equal(await page.locator('#general').inputValue(),'新增意见测试');
 assert.equal(await page.locator('#WALL-01 > td').first().innerText(),original);
 await page.locator('#filter').selectOption('filled');
 assert.equal(await page.locator('#rows tr:visible').count(),1);
 await page.screenshot({path:path.join(out,'review-desktop.png')});
 async function download(button,name){const ready=page.waitForEvent('download');await page.locator(button).click();const file=await ready,target=path.join(out,name);await file.saveAs(target);assert.equal(await file.failure(),null);return target;}
 const json=await download('#saveJson','review.json');
 const packet=JSON.parse(await fs.readFile(json,'utf8'));
 assert.equal(packet.catalog.kind,'wall-design-review-v1');
 assert.equal(packet.reviews['WALL-01'].request,note);
 const md=await download('#saveMd','review.md');assert((await fs.readFile(md,'utf8')).includes(note));
 const saved=await download('#saveHtml','review-saved.html');
 await page.goto(pathToFileURL(saved).href);
 assert.equal(await page.locator('#rows tr:visible').count(),36);
 assert.equal(await page.locator('#note-WALL-01').inputValue(),note);
 assert.equal(await page.locator('#WALL-01 [data-field=priority]').inputValue(),'优先');
 assert.equal(await page.locator('#accept-WALL-01').inputValue(),'重新进入时保留缺口');
 assert.equal(await page.locator('#general').inputValue(),'新增意见测试');
 await page.locator('#note-WALL-01').fill('保存后继续修改');
 await page.locator('#jsonFile').setInputFiles(json);
 assert.equal(await page.locator('#note-WALL-01').inputValue(),'保存后继续修改');
 assert.match(await page.locator('#toast').innerText(),/冲突/);
 await page.setViewportSize({width:390,height:844});
 assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
 await page.screenshot({path:path.join(out,'review-mobile.png')});
 await page.emulateMedia({media:'print'});
 assert.equal(await page.locator('#WALL-01 .print-review').isVisible(),true);
 assert.equal(await page.locator('#note-WALL-01').isVisible(),false);
 assert.deepEqual(errors,[]);
 console.log('PASS: separate review fields, draft restore, filters, HTML/JSON/Markdown export, reopen, import conflicts, mobile, print.');
 }finally{await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
