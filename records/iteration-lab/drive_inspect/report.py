import json,itertools
from pathlib import Path
from PIL import Image,ImageDraw
p=Path('.codex_tmp/drive_inspect')
data=json.loads((p/'data.json').read_text())
pages=['drive_006','drive_063','drive_150']+[x.stem for x in p.glob('*005.png') if not x.name.startswith('drive')]
im=Image.new('RGB',(3*440,((len(pages)+2)//3)*266))
for i,s in enumerate(pages):
 x=(i%3)*440;y=(i//3)*266
 im.paste(Image.open(p/(s+'.png')).resize((440,248)),(x,y))
 ImageDraw.Draw(im).text((x+8,y+248),s)
im.save(p/'sheet.jpg')
for st, rows in itertools.groupby(data,key=lambda r:r[0]):
 rows=list(rows); d=rows[-1]; print(st, 'pos', [round(x,1) for x in d[2:7]],'N',len(d[7]),'buttons',len(d[8]))
 diffs={k: (v,d[7][k]) for k,v in rows[0][7].items() if k in d[7] and v!=d[7][k]}
 if st=='drive':
  hist={}
  for r in rows[6:]:
   for k,v in r[7].items(): hist.setdefault(k,set()).add(tuple(v))
  for k,v in hist.items():
   if len(v)>1:print(' changed',k, list(v)[:3])
 for k,v in d[8].items():
  if v[1]<0 or v[2]<0 or v[1]+v[3]>1152 or v[2]+v[4]>648:print('outside', k[-35:],v)
 for (k,a),(l,b) in itertools.combinations(d[8].items(),2):
  if min(a[1]+a[3],b[1]+b[3])-max(a[1],b[1])>1 and min(a[2]+a[4],b[2]+b[4])-max(a[2],b[2])>1:print('overlap',k.split('/')[-1],l.split('/')[-1],a,b)
