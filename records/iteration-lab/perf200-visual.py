from pathlib import Path
import json, sys
import numpy as np
from PIL import Image

out = Path(__file__).resolve().parent / "perf200-pixels" / sys.argv[1]
results = []
for i in range(4):
    frames = {s: np.asarray(Image.open(out / f"{s}-{i}.png").convert("RGB")).astype(np.int16) for s in ("baseline", "control", "candidate")}
    before = frames["baseline"]
    cand = frames["candidate"]
    control = int((before != frames["control"]).any(axis=2).sum())
    diff = np.abs(before - cand).max(axis=2)
    mask = diff > 0
    yy, xx = np.unravel_index(diff.argmax(), diff.shape)
    color = before[yy,xx].tolist(), cand[yy,xx].tolist()
    xy = np.argwhere(mask)
    bounds = None if not xy.size else (xy.min(axis=0)[::-1].tolist(),xy.max(axis=0)[::-1].tolist())
    results.append(dict(scene=i, control=control, different=int(mask.sum()), above8=int((diff > 8).sum()), above32=int((diff > 32).sum()), maximum=int(diff.max()), worst=[int(xx), int(yy)], colors=color, bbox=bounds))
    highlight = (np.clip(before * 0.26, 0.,255.)).astype("uint8")
    highlight[mask] = [255, 0, 160]
    Image.fromarray(highlight).save(out / f"diff-{i}.png")
(out / "result.json").write_text(json.dumps(results, indent=2),encoding="utf8")
for r in results: print(r)

