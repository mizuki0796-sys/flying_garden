"""Inspect the real CLI outputs; no artwork generation or frame repair."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

from PIL import Image

parser = argparse.ArgumentParser()
parser.add_argument('--run-dir', type=Path, required=True)
parser.add_argument('--source', type=Path, required=True)
args = parser.parse_args()
root = args.run_dir.resolve()
frames = sorted((root / 'frames' / 'keyed').glob('*.png'))
assert frames, 'No keyed PNG frames'
dimensions = set()
for path in frames:
    with Image.open(path) as im:
        assert im.mode == 'RGBA', f'Not RGBA: {path}'
        dimensions.add(im.size)
        alpha = im.getchannel('A')
        assert alpha.getextrema()[0] == 0, f'No transparency: {path}'
        assert alpha.getextrema()[1] > 0, f'Empty frame: {path}'
        assert all(alpha.getpixel(p) == 0 for p in [(0, 0), (im.width - 1, 0), (0, im.height - 1), (im.width - 1, im.height - 1)]), f'Opaque corner: {path}'
assert len(dimensions) == 1, 'Frame sizes differ'

animations = []
for suffix in ['gif', 'webp']:
    files = list((root / 'loop').glob(f'*.{suffix}'))
    assert len(files) == 1, f'Expected one {suffix}'
    with Image.open(files[0]) as im:
        durations = []
        for i in range(im.n_frames):
            im.seek(i)
            im.load()
            durations.append(im.info.get('duration', 0))
        assert im.n_frames > 1
        assert sum(durations) > 0
        animations.append({'file': str(files[0]), 'frames': im.n_frames, 'size': im.size, 'duration_ms': sum(durations), 'loop': im.info.get('loop')})

result = {
    'status': 'passed',
    'scope': 'Local example conversion, sprite-gen video-frames, sprite-gen video-loop; no AI generation or paid calls.',
    'skill_version': '3.4.0',
    'upstream_commit': 'dddcc1013f7b5587a5eabd8609a5b42dd8aa7c26',
    'source': str(args.source),
    'source_sha256': hashlib.sha256(args.source.read_bytes()).hexdigest(),
    'keyed_png_frames': len(frames),
    'keyed_frame_size': list(next(iter(dimensions))),
    'all_frames_rgba_with_transparent_corners': True,
    'animations': animations,
}
(root / 'verification.json').write_text(json.dumps(result, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(result, ensure_ascii=False, indent=2))
