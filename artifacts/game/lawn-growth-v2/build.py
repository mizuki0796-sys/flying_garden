"""Build comparison images from generated meadow textures and the Godot ground pass."""
from pathlib import Path
import json
import subprocess
import sys
import tempfile
from html import escape

import numpy as np
from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parent
data = json.loads((root / "designs.json").read_text(encoding="utf-8"))
near = Image.Resampling.NEAREST
base = Image.open(root / "base.png").convert("RGBA")
ground = np.asarray(base.crop((8, 8, 168, 136))).astype(int)
ref = np.asarray(Image.open(root / "reference.png").convert("RGB")).reshape(-1, 3).astype(float)
targets = [[48,143,62], [83,157,57], [107,189,59], [150,209,66], [199,238,65]]
palette = np.array([ref[np.square(ref-c).sum(-1).argmin()] for c in targets])
height,width = ground.shape[:2]
y,x = np.indices((height,width))
edge = np.minimum.reduce([x, width-1-x, y, height-1-y])
green = (ground[:,:,1] - ground[:,:,0] > 12) & (ground[:,:,1] - ground[:,:,2] > 24)
variants = data["variants"]
stages = ["cut","growing","mature"]

def render(entry, tool):
    key, name, intent, _ = entry
    folder = root / "designs" / key
    folder.mkdir(exist_ok=True, parents=True)
    with tempfile.TemporaryDirectory() as temp:
        raw = Path(temp) / "sample.png"
        quilt = Path(temp) / "quilt.png"
        Image.open(root / "originals" / (key+".png")).convert("RGB").resize((184,184), Image.Resampling.BOX).save(raw)
        subprocess.run([tool,"background-tile","--source",str(raw),"--out",str(quilt),"--axis","xy","--period","160","--overlap","20","--report",str(folder/"seams.json")],check=True,stdout=subprocess.DEVNULL)
        original = np.asarray(Image.open(quilt).convert("RGB").resize((width,height),near)).astype(float)
    distances = np.square(original[:,:,None,:]-palette).sum(-1)
    index = distances.argmin(-1)
    ink = palette[index].astype("uint8")
    if key == "06":
        petals = (original[:,:,2] > 123) & (original[:,:,0] > 175) & (original[:,:,1] > 165)
        stone_highlight = ref[np.square(ref-[227,215,190]).sum(-1).argmin()]
        ink[petals] = stone_highlight
    else:
        petals = np.zeros((height,width),dtype=bool)
    # Connected patches emerge at the same locations in both growth frames.
    rng = np.random.default_rng(int(key))
    low = Image.fromarray(rng.integers(0,256,(8,10),dtype="uint8"))
    field = np.asarray(low.resize((width,height),Image.Resampling.BICUBIC)).astype(float)
    field -= np.maximum(0,6-edge)*24
    field += (index-2)*4
    for stage, threshold in zip(stages,[320,145,32]):
        mask = green & (edge>=2) & (field>threshold) & ((index!=2)|petals)
        overlay = Image.fromarray(np.dstack((ink,np.uint8(mask)*255)))
        overlay.save(folder/(stage+".png"))
        view = base.copy()
        view.alpha_composite(overlay,(8,8))
        assert np.array_equal(np.asarray(view)[136:],np.asarray(base)[136:])
        if stage=="cut": assert view.tobytes()==base.tobytes()
        view.save(folder/(stage+"-view.png"))
    return folder

def text_at(canvas,xy,s,size,bold=False):
    font = ImageFont.truetype("C:/Windows/Fonts/"+("msyhbd.ttc" if bold else "msyh.ttc"),size)
    ImageDraw.Draw(canvas).text(xy,s,font=font,fill="#283e30")

def gallery():
    board = Image.new("RGB",(1260,1328),"#f4f1e6")
    text_at(board,(36,17),"闲置草地  /  连片长势",40,True)
    text_at(board,(39,77),"每幅为游戏内四格草地大小，依次为采后、生长中、成熟。",21)
    articles=[]
    for i,(key,name,intent,_) in enumerate(variants):
        left,top=35+(i%2)*621,125+(i//2)*237
        text_at(board,(left,top),key+"   "+name,24,True)
        figures=[]
        for j,(stage,label) in enumerate(zip(stages,["采后","生长中","可采集"])):
            url=f"designs/{key}/{stage}-view.png"
            im=Image.open(root/url)
            board.paste(im,(left+j*187,top+40),im)
            figures.append(f'<figure><img alt="{name} · {label}" src="{url}"><figcaption>{label}</figcaption></figure>')
        text_at(board,(left,top+200),intent,15)
        articles.append(f'<article><h2>{key}　{name}</h2><section>{"".join(figures)}</section><p>{escape(intent)}</p><a href="originals/{key}.png">查看生成原画</a></article>')
    board.save(root/"overview.png")
    (root/"index.html").write_text('''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>闲置草地 · 第二版</title><style>*{box-sizing:border-box}body{background:#f4f1e6;color:#283e30;font:17px/1.6 system-ui,sans-serif;max-width:1210px;margin:auto;padding:26px}main{display:grid;gap:16px;grid-template-columns:repeat(auto-fit,minmax(min(490px,100%),1fr))}article{border-top:1px solid #a8b19c;padding:10px 0 18px}section{display:flex}figure{margin:0;text-align:center;width:33.33%}img{width:100%;image-rendering:pixelated}figcaption,a{font-size:14px;color:#3d6244}p{margin:7px 0}</style><h1>闲置草地 · 第二版</h1><p>每幅展示四格连片草皮。沿用游戏地面的草绿和阴影色，采集后恢复原草皮。</p><main>'''+''.join(articles)+'</main></html>',encoding="utf-8")

if __name__=="__main__":
    for v in variants:
        if len(sys.argv)<3 or v[0] in sys.argv[2:]:
            render(v,sys.argv[1])
    if all((root/"designs"/v[0]/"mature-view.png").exists() for v in variants):
        gallery()
