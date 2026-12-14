"""Check immutable inputs and screenshot regressions; never edit artwork."""
from pathlib import Path
import hashlib
import json
import statistics
from PIL import Image

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
inputs = json.loads((HERE/'input-hashes.json').read_text())
for path, expected in inputs.items():
    assert hashlib.sha256((ROOT/path).read_bytes()).hexdigest() == expected, path


def metrics(path):
    image = Image.open(path).convert('RGB')
    assert image.size == (1600, 1000)
    wood = image.crop((316,160,636,877))
    light = sum(r>180 and g>180 and b>160 for r,g,b in wood.get_flattened_data())
    ratios = []
    for y in range(160,825,51):
        pixels = list(image.crop((1212,y,1276,y+51)).get_flattened_data())
        ratios.append(sum(r>b*1.35 and r>g*1.25 and r>60 for r,g,b in pixels)/len(pixels))
    return {'wood_light_pixels':light, 'rust_row_max':max(ratios),
            'rust_row_std':statistics.pstdev(ratios), 'rust_mean':statistics.mean(ratios)}


before = metrics(HERE/'before-v2/01-closeup.png')
after = metrics(HERE/'01-closeup.png')
assert after['wood_light_pixels'] < before['wood_light_pixels']*0.2
assert after['rust_row_std'] < before['rust_row_std']*0.5
assert after['rust_mean'] > before['rust_mean']*0.6, 'Do not pass by removing rust'
report = json.loads((HERE/'verification.json').read_text())
assert report['widths'] == [5,4,3,2,1]
assert len(report['screenshots']) == 3
assert report['contour_subdivisions'] == 1
old_diagonal = Image.open(HERE/'before-v2/03-diagonal.png').convert('RGB')
new_diagonal = Image.open(HERE/'03-diagonal.png').convert('RGB')


def sky(c):
    return abs(c[0]-165)<3 and abs(c[1]-215)<3 and abs(c[2]-232)<3


silhouette_changes = sum(sky(old_diagonal.getpixel((x,y))) != sky(new_diagonal.getpixel((x,y)))
                         for y in range(160,864) for x in range(60,1540))
assert silhouette_changes == 0, 'Preserve the original staircase, not a smooth diagonal'
report.update({'immutable_inputs':len(inputs),'game_and_sources_unchanged':True,
               'diagonal_silhouette_changed_pixels':silhouette_changes,
               'before_metrics':before,'after_metrics':after,
               'metric_note':'Color-threshold screenshot regression heuristics, not physical corrosion measurements.'})
(HERE/'verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(report,ensure_ascii=False))
