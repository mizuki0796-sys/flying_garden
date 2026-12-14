exec(open(".codex_tmp/flicker_video.py",encoding="utf-8-sig").read().split("canvas=Image.new")[0])
out=Image.new("RGB",(750,144)); d=ImageDraw.Draw(out)
for j,i in enumerate((408,409,410)):
 v.set(1,i);ok,fr=v.read()
 out.paste(Image.fromarray(fr[185:307,515:765,::-1]),(250*j,0)); d.text((250*j+8,126),f"{i/30:.3f} s")
out.save(".codex_tmp/flicker-three-frames.png")
