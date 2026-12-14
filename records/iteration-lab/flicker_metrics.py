exec(open(".codex_tmp/flicker_video.py",encoding="utf-8-sig").read().split("canvas=Image.new")[0])
v.set(1,0); dif=[]; prev=None; data=[]
for i in range(n):
 ok,f=v.read()
 if not ok: break
 fr=cv2.resize(f,(566,276))
 if prev is not None:
  df=cv2.absdiff(prev,fr).mean(2)
  dif.append((round(df.mean(),1),i,round((df>15).mean(),2)))
 prev=fr
 if i in [59,60,410,414,415]: cv2.imwrite(f".codex_tmp/flicker_{i}.jpg",f)
print(sorted(dif,reverse=True)[:45])
print("last 10s",sorted(dif[530:],reverse=True)[:20])
