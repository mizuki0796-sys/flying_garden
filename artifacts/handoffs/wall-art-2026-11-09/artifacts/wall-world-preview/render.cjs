const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { chromium } = require('C:/Users/USER/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const root = path.resolve(__dirname, '../..');
const assets = path.join(root, 'asset-library/01_islands_sky/flying_garden_wall_tiles_v1');
const visual = 'C:/Users/USER/.codex/visualizations/2026/11/09/01a1bee0-b7c1-78c2-82e2-76f3f7635e74/wall-world.html';
const sources = [
  ['wall_04_log_concept_v1.png', [140,120,1120,785]],
  ['wall_rubble_concept_v1.png', [150,125,1100,805]],
  ['wall_concrete_concept_v1.png', [185,175,1030,745]],
  ['wall_05_reinforced_concrete_concept_v1.png', [178,132,1048,755]],
  ['wall_alloy_concept_v1.png', [98,102,1204,820]]
];
(async()=>{
  const browser=await chromium.launch({executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe',headless:true});
  try {
    const page=await browser.newPage({viewport:{width:1660,height:1200},deviceScaleFactor:1});
    const errors=[];page.on('pageerror',e=>errors.push(e.message));
    const textures=[];
    for(const [file,crop] of sources) {
      const uri='data:image/png;base64,'+fs.readFileSync(path.join(assets,file)).toString('base64');
      textures.push(await page.evaluate(async ({uri,crop})=>{
        const image=new Image();image.src=uri;await image.decode();
        const canvas=document.createElement('canvas');canvas.width=160;canvas.height=128;
        const c=canvas.getContext('2d');c.imageSmoothingEnabled=false;
        const [sx,sy,sw,sh]=crop, scale=Math.max(160/sw,128/sh);
        c.drawImage(image,sx,sy,sw,sh,(160-sw*scale)/2,(128-sh*scale)/2,sw*scale,sh*scale);
        const pixels=c.getImageData(0,0,160,128).data;let r=0,g=0,b=0,n=0;
        for(let i=0;i<pixels.length;i+=4)if(pixels[i+3]>128){r+=pixels[i];g+=pixels[i+1];b+=pixels[i+2];n++;}
        return {uri:canvas.toDataURL(),average:`rgb(${Math.round(r/n)},${Math.round(g/n)},${Math.round(b/n)})`};
      },{uri,crop}));
    }
    const fragment=fs.readFileSync(path.join(__dirname,'preview.fragment.html'),'utf8').replace('__TEXTURES__',JSON.stringify(textures));
    assert(Buffer.byteLength(fragment)<1000000);
    fs.writeFileSync(visual,fragment);
    const styles='<style>:root{--font-size-base:14px;--background:#f5f3ed;--foreground:#202b33;--green:#537448;--border:#bbbcb3;}body{margin:24px;font-family:"Microsoft YaHei",sans-serif}.viz-row{display:flex;gap:12px;flex-wrap:wrap}.btn{padding:10px 16px;font:inherit;border:1px solid #bbbcb3;background:transparent;border-radius:5px}.btn[aria-pressed=true]{background:#202b33;color:#f5f3ed}.text-small{font-size:14px}</style>';
    fs.writeFileSync(path.join(__dirname,'preview.html'),'<!doctype html><meta charset="utf-8">'+styles+fragment);
    await page.setContent(styles+fragment);
    await page.waitForFunction(()=>window.wallPreview?.ready);
    const checks=await page.evaluate(()=>{
      const {material:m,widths,hp,edges}=window.wallPreview;
      const counts=[0,0,0,0,0];
      for(let x=9995;x<10055;x++){const k=m(x+.5,.5);if(k>=0)counts[k]++;}
      return {counts,widths,hp,edges,center:m(0,0),inside:m(9999.5,0),outer:m(10015,0),boundaries:[10000,10005,10009,10012,10014].map(r=>m(r,0)),symmetry:m(-10011,0)===m(0,10011),diameter:2*(10000+edges[5])};
    });
    assert.deepEqual(checks.counts,[5,4,3,2,1]);
    assert.deepEqual(checks.hp,[3,5,7,9,11]);
    assert.deepEqual(checks.edges,[0,5,9,12,14,15]);
    assert.deepEqual(checks.boundaries,[0,1,2,3,4]);
    assert.equal(checks.center,-1);assert.equal(checks.inside,-1);assert.equal(checks.outer,-1);assert(checks.symmetry);assert.equal(checks.diameter,20030);
    await page.locator('canvas').screenshot({path:path.join(__dirname,'local.png')});
    await page.getByRole('button',{name:'整体 · 真实比例'}).click();
    await page.locator('canvas').screenshot({path:path.join(__dirname,'overall.png')});
    assert.equal(await page.locator('[data-view="overall"]').getAttribute('aria-pressed'),'true');
    await page.getByRole('button',{name:'局部 · 15 格墙厚'}).click();
    assert.equal(await page.locator('[data-view="local"]').getAttribute('aria-pressed'),'true');
    await page.setViewportSize({width:390,height:900});
    assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
    assert.deepEqual(errors,[]);
    fs.writeFileSync(path.join(__dirname,'verification.json'),JSON.stringify({innerRadius:10000,outerRadius:10015,order:[4,1,2,5,3],hpBaseline:'初级普通地块的单块血量',sources,checks,errors},null,2));
    console.log(JSON.stringify({visual,checks,errors}));
  } finally {await browser.close();}
})().catch(e=>{console.error(e);process.exitCode=1;});
