from pathlib import Path
import cv2, numpy as np
from PIL import Image,ImageDraw
p=next((Path.home()/"Videos").rglob("*223910.mp4"))
v=cv2.VideoCapture(str(p)); n=int(v.get(7)); fps=v.get(5); print(p,n,fps,v.get(3),v.get(4))
def tile(fr):
 return Image.fromarray(cv2.cvtColor(cv2.resize(fr,(400,225)),cv2.COLOR_BGR2RGB))
canvas=Image.new("RGB",(1200,5*247)); d=ImageDraw.Draw(canvas)
for j,i in enumerate(np.linspace(0,n-1,15).astype(int)):
 v.set(0+cv2.CAP_PROP_POS_FRAMES,int(i)); ok,fr=v.read()
 if ok:
  x=j%3*400;y=j//3*247;canvas.paste(tile(fr),(x,y));d.text((x,y+225),f"{i} {i/fps:.2f}s")
canvas.save(".codex_tmp/flicker_contact.jpg")
