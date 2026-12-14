import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

p = Path("artifacts/game/lawn-growth-designs")
data = json.loads((p / "designs.json").read_text(encoding="utf-8"))
ground = Image.open(data["ground"]).convert("RGBA").crop((286, 186, 1092, 831)).resize((80, 64), Image.Resampling.NEAREST)
(p / "tiles").mkdir(exist_ok=True)
stages = ["cut", "growing", "ripe"]
board = Image.new("RGB", (1420, 1340), "#f5f2e7")
draw = ImageDraw.Draw(board)
def label(x, y, s, size, bold=False, color="#283e30"):
    font = ImageFont.truetype("C:/Windows/Fonts/msyhbd.ttc" if bold else "C:/Windows/Fonts/msyh.ttc", size)
    draw.text((x, y), s, fill=color, font=font)
label(45, 20, "飞行花园  /  草坪长势选稿", 44, True)
label(47, 83, "每组从左至右为采后、生长中、可采集。植被叠在现有草地顶面，每格按 80 × 64 逻辑像素预览。", 20)
for idx, v in enumerate(data["variants"]):
    x = 40 + idx % 2 * 695
    y = 145 + idx // 2 * 235
    id_ = v["id"]
    label(x, y, id_ + "   " + v["name"], 27, True)
    strip = Image.new("RGB", (250,64), "#f5f2e7")
    for i, stage in enumerate(stages):
        im = Image.open(p / "sprites" / id_ / (stage + ".png")).convert("RGBA")
        assert im.size == (80,64) and im.getchannel("A").getextrema() == (0,255)
        tile = ground.copy()
        tile.alpha_composite(im)
        strip.paste(tile, (85*i,0), tile)
    tiles = strip.resize((500,128), Image.Resampling.NEAREST)
    tiles.save(p / "tiles" / (id_ + ".png"))
    board.paste(tiles, (x,y+47))
    intent = v["intent"]
    if len(intent) <= 35:
        label(x, y+180, intent, 18)
    else:
        split = intent.rfind("，", 10, 32) + 1 or 27
        label(x, y+180, intent[:split], 18)
        label(x, y+205, intent[split:], 18)
board.save(p / "overview.png")
