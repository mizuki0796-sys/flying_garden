from pathlib import Path
import hashlib
import json
import shutil
import zipfile

root = Path(__file__).resolve().parents[2]
destination = root / 'artifacts/handoffs/wall-art-2026-11-09'
destination.mkdir(parents=True, exist_ok=False)
archive = destination.with_suffix('.zip')
assert not archive.exists(), 'Do not overwrite an existing handoff archive'

files = set()
for directory in [
    'asset-library/01_islands_sky/flying_garden_wall_tiles_v1',
    'asset-library/01_islands_sky/flying_garden_tile_style_reference',
    'artifacts/wall-world-preview',
]:
    for file in (root / directory).rglob('*'):
        if file.is_file() and file.suffix.lower() in {'.png', '.md', '.txt', '.json', '.gd', '.cjs', '.html'}:
            files.add(file.relative_to(root))
files.update(p.relative_to(root) for p in (root / 'docs/guides/complex_ui').glob('*WALL*.md'))
files.update(p.relative_to(root) for p in (root / 'game/assets/pixel_v2/terrain').glob('*.png'))
files.update(Path(p) for p in [
    'AGENTS.md', 'docs/guides/STYLE_GUIDE.md',
    'docs/guides/COMPLEX_UI_ANIMATION_GUIDE.md', 'docs/guides/complex_ui/BRIEF.md',
    'game/scripts/pixel_terrain.gd', 'game/scripts/island_tiles.gd',
    'game/scripts/terrain_mesh_cache.gd',
    'artifacts/handoffs/build_wall_art_package.py',
])
for relative in sorted(files):
    target = destination / relative
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(root / relative, target)

(destination / 'README.md').write_text('''# flying_garden 墙体美术工作对接包

归档日期：2026-11-09。状态：候选素材与预览，未最终采用，未接入游戏。

请先阅读 [工作对接文件](docs/guides/complex_ui/WALL_ART_HANDOFF_2026-11-09.md)。

## 快速查看

- [当前十二张原木大墙混排](artifacts/wall-world-preview/wood-mix-12.png)
- [六张原版变体](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/wood_variants_a/overview.png)
- [六张旧化变体](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/wood_variants_aged_v1/overview.png)
- [五种基础墙块目录](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/README.md)
- [100 格浮岛同尺度对比](artifacts/wall-world-preview/island-100-comparison.png)
- [围墙整体与局部](artifacts/wall-world-preview/preview.html)

最新配置：内到外 4→1→2→5→3，厚度 5/4/3/2/1，总厚 15 格；每块血量为初级普通地块的 3/5/7/9/11 倍；内径 20000 格。

下一项：原木墙块要像空岛一样连续衔接，消除直接堆叠感。此项尚未执行完成；用户拍板后才能采用。

目录保留项目相对路径，原版和旧化版同名 a1—a6 位于不同文件夹，勿混放覆盖。历史 continuity-candidate-a 文件仅供追溯，不是当前母版。

这是工作素材包，不是完整可运行工程。没有打包引擎、插件、依赖和整个游戏；代码快照用于对照，不应直接覆盖现有项目。没有加入无关功能修改。

MANIFEST.json 保存包内各文件大小和 SHA-256；ZIP 已逐项校验。
''', encoding='utf-8')

entries = []
for file in sorted(destination.rglob('*')):
    if file.is_file():
        entries.append({'path': file.relative_to(destination).as_posix(),
                        'bytes': file.stat().st_size,
                        'sha256': hashlib.sha256(file.read_bytes()).hexdigest()})
manifest = {'date': '2026-11-09', 'status': 'handoff_not_approved_for_game',
            'wall_order': [4, 1, 2, 5, 3], 'widths': [5, 4, 3, 2, 1],
            'hp_multipliers': [3, 5, 7, 9, 11], 'files': entries}
(destination / 'MANIFEST.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding='utf-8')
assert len(list((destination / 'asset-library/01_islands_sky/flying_garden_wall_tiles_v1').glob('wood_variants*/a?.png'))) == 12
for relative in files:
    assert hashlib.sha256((root / relative).read_bytes()).digest() == hashlib.sha256((destination / relative).read_bytes()).digest()
with zipfile.ZipFile(archive, 'x', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as bundle:
    for file in sorted(destination.rglob('*')):
        if file.is_file():
            bundle.write(file, file.relative_to(destination).as_posix())
with zipfile.ZipFile(archive) as bundle:
    assert bundle.testzip() is None
    assert len(bundle.namelist()) == len(entries) + 1
    for entry in entries:
        assert hashlib.sha256(bundle.read(entry['path'])).hexdigest() == entry['sha256']
summary = {'archive': str(archive), 'file_count': len(entries) + 1,
           'zip_bytes': archive.stat().st_size, 'zip_sha256': hashlib.sha256(archive.read_bytes()).hexdigest(),
           'source_copy_hashes_match': True, 'archive_crc_and_hashes_match': True}
archive.with_suffix('.verification.json').write_text(json.dumps(summary, ensure_ascii=False, indent=2), encoding='utf-8')
print(json.dumps(summary, ensure_ascii=False))
