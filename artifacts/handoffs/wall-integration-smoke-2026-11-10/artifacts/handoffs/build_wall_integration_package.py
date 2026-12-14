"""Package current wall art without modifying source PNGs or the game."""
from pathlib import Path
import hashlib
import html
import json
import shutil
import zipfile
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
ART = Path('asset-library/01_islands_sky/flying_garden_wall_tiles_v1')
PREVIEW = Path('artifacts/wall-world-preview')
DOC = Path('docs/guides/complex_ui/WALL_ART_INTEGRATION.md')
DEST = ROOT / 'artifacts/handoffs/wall-integration-2026-11-10'
ARCHIVE = DEST.with_suffix('.zip')


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def write_json(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2), encoding='utf-8')


def build():
    assert not DEST.exists() and not ARCHIVE.exists(), 'Existing handoff must not be overwritten'
    specs = [
        ('wood', 4, ['wood_variants_a', 'wood_variants_aged_v1'], 'wood-joined-v2.png',
         [118,100,1170,812], [118,912,1170,178], 0.3, 'wood_join_v2.gd'),
        ('rubble', 1, ['rubble_variants_aged_v1'], 'stone-mix-wall-unified.png',
         [130,105,1140,835], [130,940,1140,120], 0.4, 'stone_palette_preview.gd'),
        ('concrete', 2, ['concrete_variants_green_v1'], 'concrete-joined-v2.png',
         [166,155,1070,790], [166,945,1070,110], 0.4, 'concrete_join_v2.gd'),
        ('reinforced', 5, ['reinforced_concrete_aged_v1'], 'reinforced-continuous-wall.png',
         [150,105,1080,780], [150,885,1080,130], 0.4, None),
        ('alloy', 3, ['alloy_rust_variants_v1'], 'alloy-joined.png',
         [70,74,1263,855], [70,929,1263,120], 1/3, 'alloy_join.gd'),
    ]
    materials = []
    for layer, (key, asset_id, folders, preview, face, side, scale, script) in enumerate(specs, 1):
        variants = []
        for folder in folders:
            for number in range(1, 7):
                suffix = '-fine-rejected' if key == 'reinforced' else ''
                relative = ART / folder / f'a{number}{suffix}.png'
                path = ROOT / relative
                with Image.open(path) as im:
                    assert im.mode == 'RGBA', relative
                    alpha = im.getchannel('A')
                    assert alpha.getextrema() == (0, 255), relative
                    for x, y, w, h in [face, side]:
                        assert x >= 0 and y >= 0 and x+w <= im.width and y+h <= im.height
                    variants.append({'key': f'{folder}/a{number}', 'path': relative.as_posix(),
                                     'size': list(im.size), 'alpha_range': list(alpha.getextrema()),
                                     'sha256': digest(path)})
        layout = [1,4,2,5,3,6]
        if key == 'wood':
            layout = json.loads((ROOT/PREVIEW/'wood-mix-12-layout.json').read_text())['layout']
        elif key == 'reinforced':
            layout = [1,3,2,4,6,5]
        elif key == 'alloy':
            layout = [1,3,5,2,4,6]
        assert (ROOT/PREVIEW/preview).is_file()
        materials.append({'key': key, 'world_layer': layer, 'asset_id': asset_id,
                          'thickness_cells': 6-layer, 'hp_multiplier': 2*layer+1,
                          'variants': variants, 'source_face': face, 'source_bottom': side,
                          'preview_scale': scale, 'reference_layout': layout,
                          'layout_shape': [4,3] if key == 'wood' else [3,2],
                          'preview': (PREVIEW/preview).as_posix(),
                          'join_script': (PREVIEW/script).as_posix() if script else None,
                          'join_scope': 'whole_image_concept_only' if script is None else 'fixed_preview_layout_only',
                          'general_autotile_ready': False})
    assert sum(len(m['variants']) for m in materials) == 36
    catalog = {'version': 1, 'date': '2026-11-10', 'game_integrated': False,
               'coordinate_units': 'source and preview pixels, not game grid cells',
               'logical_cell_reference': [80,64], 'inner_diameter_cells': 20000,
               'radial_boundaries': [10000,10005,10009,10012,10014,10015],
               'materials': materials}
    write_json(ROOT/ART/'integration_catalog.json', catalog)

    files = set()
    for directory in [ART, PREVIEW]:
        files.update(p.relative_to(ROOT) for p in (ROOT/directory).rglob('*')
                     if p.is_file() and p.suffix.lower() in {'.png','.md','.txt','.json','.gd','.cjs','.html'})
    files.update(p.relative_to(ROOT) for p in (ROOT/'docs/guides/complex_ui').glob('*WALL*.md'))
    files.update(Path(p) for p in ['AGENTS.md', 'docs/guides/STYLE_GUIDE.md',
                 'docs/guides/COMPLEX_UI_ANIMATION_GUIDE.md', 'docs/guides/complex_ui/BRIEF.md',
                 'game/art_templates/complex_ui/stone_palette.gdshader',
                 'artifacts/handoffs/build_wall_integration_package.py'])
    files.add(DOC)
    DEST.mkdir()
    for relative in sorted(files):
        target = DEST/relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ROOT/relative, target)
        assert digest(ROOT/relative) == digest(target)
    for name in ['pixel_terrain.gd', 'island_tiles.gd', 'thick_wall.gd', 'terrain_mesh_cache.gd']:
        target = DEST/'reference-code'/name
        target.parent.mkdir(exist_ok=True)
        shutil.copy2(ROOT/'game/scripts'/name, target)
    (DEST/'game/project.godot').write_text('''config_version=5
[application]
config/name="Wall art preview only"
[rendering]
renderer/rendering_method="gl_compatibility"
textures/default_filters/use_nearest_mipmap_filter=false
''', encoding='utf-8')
    (DEST/'README.md').write_text('''# 五种墙块接入资料包 · 2026-11-10

先读 [当前接入说明](docs/guides/complex_ui/WALL_ART_INTEGRATION.md)，打开 [素材浏览](index.html)。
机器清单：[integration_catalog.json](asset-library/01_islands_sky/flying_garden_wall_tiles_v1/integration_catalog.json)。

当前36张单块、5张基础母版、五种整墙效果、连接脚本、局部patch/mask、提示词和验证记录均已归档。
内到外为原木→碎石→混凝土→整体水泥→合金，素材编号4→1→2→5→3。

连接补绘仅适配已有固定布局；整体水泥为整幅生成效果，尚无可复用接缝层。未接入游戏，不是通用自动拼接资源包。
game/project.godot只用于复现预览；reference-code是当前游戏代码参考，禁止整包覆盖游戏。
旧文档、旧效果、raw和制作脚本为溯源，当前选择以清单和当前接入说明为准。部分历史脚本需本机依赖；当前四类连接复现见接入说明。
MANIFEST.json记录包内文件哈希；不要改动交接包原件，在副本里运行会重写预览结果的脚本。
''', encoding='utf-8')
    sections = []
    names = ['原木', '碎石', '混凝土砌块', '整体钢筋水泥', '铆钉合金']
    for name, material in zip(names, materials):
        cards = ''.join(f'<a href="{v["path"]}"><img loading="lazy" src="{v["path"]}"><span>{html.escape(v["key"])}</span></a>' for v in material['variants'])
        sections.append(f'<section><h2>{material["world_layer"]}. {name}</h2><img class="wall" src="{material["preview"]}"><div class="grid">{cards}</div></section>')
    (DEST/'index.html').write_text('''<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>五种墙块素材</title><style>body{margin:24px auto;max-width:1200px;padding:16px;background:#edf1ec;color:#203742;font:16px system-ui}img{max-width:100%;image-rendering:pixelated}.wall{max-height:560px}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(230px,1fr));gap:16px}.grid a{padding:12px;background:#d6ddd8;color:inherit;text-decoration:none}.grid span{display:block;overflow-wrap:anywhere}section{margin:40px 0}</style><h1>五种墙块 · 当前素材与整墙效果</h1><p>36张独立素材。连接层适用于固定预览布局；第四层为整幅效果稿。尚未接入游戏。</p><p><a href="docs/guides/complex_ui/WALL_ART_INTEGRATION.md">接入说明</a></p>''' + ''.join(sections) + '</html>', encoding='utf-8')
    entries = [{'path': p.relative_to(DEST).as_posix(), 'bytes': p.stat().st_size, 'sha256': digest(p)}
               for p in sorted(DEST.rglob('*')) if p.is_file()]
    write_json(DEST/'MANIFEST.json', {'date': '2026-11-10', 'current_variants': 36, 'files': entries})
    with zipfile.ZipFile(ARCHIVE, 'x', compression=zipfile.ZIP_DEFLATED, compresslevel=6) as bundle:
        for p in sorted(DEST.rglob('*')):
            if p.is_file():
                bundle.write(p, p.relative_to(DEST).as_posix())
    with zipfile.ZipFile(ARCHIVE) as bundle:
        assert bundle.testzip() is None
        assert len(bundle.namelist()) == len(entries)+1
        for entry in entries:
            assert hashlib.sha256(bundle.read(entry['path'])).hexdigest() == entry['sha256']
    summary = {'archive': str(ARCHIVE), 'file_count': len(entries)+1, 'current_variants': 36,
               'zip_bytes': ARCHIVE.stat().st_size, 'zip_sha256': digest(ARCHIVE),
               'source_copy_hashes_match': True, 'archive_crc_and_hashes_match': True}
    write_json(ARCHIVE.with_suffix('.verification.json'), summary)
    print(json.dumps(summary, ensure_ascii=False))


if __name__ == '__main__':
    build()
