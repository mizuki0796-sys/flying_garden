from PIL import Image
from pathlib import Path
im = Image.open(Path(__file__).with_name('source.png'))
out = Path('game/assets/ui')
# The central bands stretch independently to keep leaves and gear teeth square.
def pack(name,x,y,dx,dy):
    patch=Image.new('RGBA',(dx[-1],dy[-1]))
    for i in range(len(x)-1):
        for j in range(len(y)-1):
            tile=im.crop((x[i],y[j],x[i+1],y[j+1]))
            patch.paste(tile.resize((dx[i+1]-dx[i],dy[j+1]-dy[j]),Image.Resampling.NEAREST),(dx[i],dy[j]))
    alpha=patch.getchannel('A').point(lambda v:255 if v>=150 else 0)
    patch=patch.convert('RGB').quantize(32,dither=Image.Dither.NONE).convert('RGBA')
    patch.putalpha(alpha)
    patch.save(out/('mosaic_'+name+'.png'))
pack('rail',[16,170,1405,1526],[28,132,213,285],[0,31,906,938],[0,16,47,59])
pack('weather',[70,210,515,554],[655,709,857,961],[0,34,183,197],[0,12,61,81])
pack('tools',[1178,1212,1276,1359],[314,387,571,669,877,971],[0,12,61,82],[0,16,188,211,425,441])
