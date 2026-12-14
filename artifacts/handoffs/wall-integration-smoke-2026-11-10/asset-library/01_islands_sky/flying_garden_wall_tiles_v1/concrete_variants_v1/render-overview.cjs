const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const assert = require('node:assert/strict');
const {chromium} = require('C:/Users/USER/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const hash = file => crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
(async()=>{
  const source = path.join(__dirname,'../wall_concrete_concept_v1.png');
  assert.equal(hash(source),'fa547ecb72cc303fdb489c654f3784595950615869c5eafec0bfcd9193edeb36');
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
  try {
    const page=await browser.newPage({viewport:{width:1560,height:1050},deviceScaleFactor:1});
    const ids=['a1','a2','a3','a4','a5','a6'];
    const captions=['规整砌块','长块错缝','短块交错','轻微磨角','局部磨损','岁月痕迹'];
    const files=ids.map(id=>({id,sha256:hash(path.join(__dirname,id+'.png'))}));
    assert.equal(new Set(files.map(f=>f.sha256)).size,6);
    const panels=ids.map((id,i)=>`<section><img alt="${id}" src="data:image/png;base64,${fs.readFileSync(path.join(__dirname,id+'.png')).toString('base64')}"><div><strong>${id}</strong> · ${captions[i]}</div></section>`).join('');
    await page.setContent(`<style>body{margin:0;background:#eaf2ed;color:#203742;font-family:'Microsoft YaHei',sans-serif}h1{font-size:30px;font-weight:500;margin:24px 42px 8px}p{margin:0 42px;font-size:18px}main{padding:14px 30px;display:grid;grid-template-columns:repeat(3,1fr);gap:14px}section{text-align:center}img{width:480px;height:384px;object-fit:contain;image-rendering:pixelated}section div{font-size:24px;margin:6px 0 16px}strong{font-size:30px;font-weight:500}</style><h1>2 号混凝土墙 / 六张砌块候选</h1><p>深灰蓝砌块 · 错缝变化 / 轻微磨损 · 尚未采用</p><main>${panels}</main>`);
    await page.locator('img').evaluateAll(imgs=>Promise.all(imgs.map(im=>im.decode())));
    const checks=await page.locator('img').evaluateAll(imgs=>imgs.map(im=>{
      const canvas=document.createElement('canvas');
      canvas.width=im.naturalWidth; canvas.height=im.naturalHeight;
      const ctx=canvas.getContext('2d'); ctx.drawImage(im,0,0);
      const data=ctx.getImageData(0,0,canvas.width,canvas.height).data;
      let transparent=0,opaque=0,green=0;
      for(let i=0;i<data.length;i+=4){
        if(data[i+3]===0) transparent++;
        if(data[i+3]>=250){
          opaque++;
          if(data[i+1]>data[i]*1.025 && data[i+1]>data[i+2]*1.35) green++;
        }
      }
      return {id:im.alt,width:canvas.width,height:canvas.height,transparent,opaque,green_fraction:green/opaque};
    }));
    assert.equal(checks.length,6);
    for(const check of checks) assert(check.transparent>0 && check.opaque>0);
    assert(checks.every(c=>c.green_fraction < 0.001));
    await page.screenshot({path:path.join(__dirname,'overview.png'),fullPage:true});
    fs.writeFileSync(path.join(__dirname,'verification.json'),JSON.stringify({status:'candidate_pending_user_approval',source_sha256:hash(source),files,checks,green_fraction_note:'Sanity check: no green plants were added.',game_integrated:false,seamless_verified:false},null,2));
    console.log(JSON.stringify(checks));
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});

