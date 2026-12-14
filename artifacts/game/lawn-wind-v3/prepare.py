"""Prepare a grass clump in game colors or encode its 160 captured Godot frames."""
import argparse
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(__file__).resolve().parent
PROJECT = OUT.parents[2]
NEAREST = Image.Resampling.NEAREST

def leaf(number):
    # Match the original grass material, including its warm upper-left edge.
    ref = Image.open(PROJECT / "artifacts/game/lawn-growth-v2/reference.png").convert("RGB")
    samples = np.asarray(ref, dtype=float).reshape(-1,3)
    ramp = np.array([samples[np.square(samples-c).sum(-1).argmin()] for c in
                     [[48,133,58],[66,151,59],[107,189,59],[150,209,66],[187,232,69]]])
    src = Image.open(OUT / "sources" / (number+".png")).convert("RGBA")
    a = src.getchannel("A").point(lambda x: 255 if x>=118 else 0)
    assert a.getbbox() and a.getextrema()==(0,255)
    src.putalpha(a)
    src = src.crop(a.getbbox())
    src.thumbnail((74,74),Image.Resampling.BOX)
    arr = np.array(src)
    rgb = arr[:,:,:3].astype(float)
    tone = np.square(rgb[:,:,None,:]-ramp).sum(-1).argmin(-1)
    arr[:,:,:3] = ramp[tone]
    arr[:,:,3] = np.where(arr[:,:,3]>110,255,0)
    (OUT/"leaves").mkdir(exist_ok=True)
    Image.fromarray(arr).save(OUT/"leaves"/(number+".png"))

def encode(number):
    directory = PROJECT / ".codex_tmp/lawn-wind-frames" / number
    paths = sorted(directory.glob("*.png"))
    assert len(paths)==160
    frames = [Image.open(f).convert("RGB") for f in paths]
    palette_image = Image.new("RGB", (196*4,186))
    for i,t in enumerate([0,15,37,86]):
        palette_image.paste(frames[t],(i*196,0))
    palette = palette_image.quantize(colors=240, dither=Image.Dither.NONE)
    encoded = [f.quantize(palette=palette,dither=Image.Dither.NONE).resize((588,558),NEAREST) for f in frames]
    encoded[0].save(OUT/(number+".gif"),save_all=True,append_images=encoded[1:],
                    duration=[60,60,60,70]*40,loop=0,optimize=False,disposal=1)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("operation",choices=["leaf","encode"])
    parser.add_argument("numbers",nargs="+")
    args=parser.parse_args()
    for number in args.numbers:
        (leaf if args.operation=="leaf" else encode)(number)
