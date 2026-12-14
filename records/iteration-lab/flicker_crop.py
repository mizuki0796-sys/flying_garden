exec(open(".codex_tmp/flicker_video.py",encoding="utf-8-sig").read().split("canvas=Image.new")[0])
panel=Image.new("RGB",(900,5*95));d=ImageDraw.Draw(panel)
for j,i in enumerate(range(402,432)):
 v.set(1,i);ok,f=v.read()
 crop=f[185:307,515:765];x=j%6*150;y=j//6*95
 panel.paste(Image.fromarray(cv2.resize(crop[:,:,::-1],(150,74))),(x,y)); d.text((x,y+74),str(i))
panel.save(".codex_tmp/tree_compare.jpg")
