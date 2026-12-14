"""Build an offline review; catalog rules are a reviewed snapshot, costs come from source."""
from pathlib import Path
import runpy, json, hashlib

HERE = Path(__file__).resolve().parent.parent
ROOT = HERE.parent.parent
c = runpy.run_path(str(HERE / 'data/catalog.py'))
rows, add = c['rows'], c['add']

def update(name, rule=None, values=None, limit=None, refs=None):
    row = next(r for r in rows if r['name'] == name)
    for key, value in [('rule', rule), ('values', values), ('limit', limit)]:
        if value is not None: row[key] = value
    if refs: row['sources'] = [c['source'](*r) for r in refs]

update('当前通关目标', '自由建设模式；已取消金币、收获次数、采集次数通关目标。', '没有强制通关条件。', '继续发展、探索和经营。', [('README.md','游戏采用自由建设模式')])
update('游戏时钟', limit='18:00–06:00 为夜间，作物生长在其他系数基础上乘 0.8。')
update('面板与暂停', limit='存档面板暂停模拟，也暂停商人倒计时；普通开发和交易面板不暂停商人倒计时。')
update('地块耐久', '地块基础耐久 100；加固后每次上限 +20，最多 400；健康系数按当前上限计算。', '引擎与作物健康系数最低 0.25。', '碰撞中加固地块先扣耐久，耗尽才崩落；普通地块仍按碰撞崩落逻辑处理。')
update('剪裁地块', values='花费 2 金 +1 木；核心、带设施或导致断岛的格不能剪裁。', limit='抓钩作业时禁止剪裁；剪裁不返还材料，回收为独立操作。')
update('农田整平', values='花费 2 金；恢复为已采尽草地，耐久恢复至当前上限。')
update('生长与成熟', values='每秒进度 =局部天气倍率 ×夜间系数 ×灾害额外系数 ×max(0.25,当前耐久/上限) ÷45。')
update('管理小屋作业', values='同周期可收获再播种；仅管理无设施且达到当前耐久上限的农田。')
update('小屋范围与重叠', '按格坐标直线距离覆盖；单座采用该小屋的作物设置，两座及以上有效小屋重叠时补种水稻。', '1/2/3 级半径 2/3/4 格；重叠区只结算一次。', '损坏或暂停小屋不参与；重叠区缺稻种等待，已有作物先正常收获。', [('island_development.gd','func farm_assignment')])
update('林木扦插', '空岛林业 I 解锁；空草地扦插后逐步成长并提供防护。', '3 木材 +1 水稻；基础成长 180 秒。', '树木有独立生命与成长阶段，并非立即长成。')
for name in ['农田修缮','普通地块修缮','房屋修缮']:
    row=next(r for r in rows if r['name']==name)
    row['rule']=row['rule'].replace('耐久恢复 100','耐久恢复当前上限').replace('恢复耐久 100','恢复耐久至当前上限')
    row['values']=row['values'].replace('hp/100','hp/当前上限')
    row['limit']=row['limit'].replace('hp=100','hp=当前上限')
update('引擎总推力', values='240×Σ[(1+0.5×(建筑级−1))×max(0.25,当前耐久/上限)]×(1+0.3×动力科技级)。')
update('连锁崩落', '按接触距离选取 1–3 格；普通地块直接崩落，加固地块先承受伤害，耐久耗尽才移除。', '加固格伤害=速度×0.9+对方质量×0.4；严重程度由双方质量与撞击速度决定。', '核心不移除；波及其他地块；建筑、作物可能丢失。')
update('合岛后的资源', limit='保存世界变化，读档后合并目标不会重新生成；航区通过对象池和变化记录恢复。', refs=[('main.gd','func _finish_hook'),('save_slots.gd','func snapshot'),('sector_pool.gd','func snapshot')])
update('防护叠加与耐久', values='保护率×地块健康×树木生命比例×lerp(0.25,1,成长进度)，多棵取最大值。', limit='幼树和受损树防护较低；采掉、枯死或崩落立即失效。')
update('地块右键菜单', values='按条件显示加固、剪裁、回收；港口可管理飞船；小屋可选作物；能源工厂可选来源。')
update('快捷键与工具', limit='F5：五档保存/读取；已移除 H/J 全岛操作；键盘工具 use_tool 无默认绑定。')
rows[:] = [r for r in rows if r['name'] != '存档与读档']
add('昼夜与林木成长','夜间叠乘','18:00–06:00 作物生长额外乘 0.8，和天气及健康系数共同生效。','白天 1.0；夜间 0.8。','夜间星空、萤火及岩浆光不降低操作面板亮度。',[('main.gd','func _night_growth')])
add('昼夜与林木成长','林木生命与成长','树木基础成长 180 秒；天气、健康影响进度；成长增加生命上限但不抹除已有损伤。','阶段生命上限 25 /45 /70 /100；雪、雷暴、飓风每秒基础伤害 0.18 /0.4 /1.0。','灾害再乘防护系数；可修缮，枯死留下已采尽草地。',[('land_systems.gd','func update_trees'),('development_rules.gd','static func tree_max_hp')])
add('地块加固与回收','逐格加固','每级科技解锁 3 次地块加固；共 15 次，每次耐久上限 +20。','基础 100 →最高 400；首次 2 金 +1 石，每次费用翻倍。','须先修好地块；实际花费单独记录用于回收。',[('land_systems.gd','func reinforce')])
add('地块加固与回收','回收投入','三级科技分别返还实际加固投入的 25% /45% /65%，每种资源向下取整。','回收操作花费 2 金 +1 木；未加固地块返还 1 石。','须满足剪裁连通性、核心与设施限制；不可重复退款。',[('land_systems.gd','func refund'),('land_systems.gd','func recycle')])
add('港口与探索飞船','建造探索飞船','研究探索飞船科技、有完好港口后可造唯一飞船。','25000 金 +1200 木 +800 石 +600 矿 +100 岩浆晶。','港口科技与建造费分别见科技、建造条目；目前飞船使用占位图形。',[('exploration_ship.gd','func construct'),('development_rules.gd','const SHIP_BUILD_COST')])
add('港口与探索飞船','充能与派遣','停泊时从主岛每秒转移 25 E；充满 500 E 后可派遣，自动寻找雷达内 2000 px 范围最近可采矿岛。','电池 500 E；货舱 24 份；基础速度 150 px/s。','充能消耗主岛能源；港口必须完好；没有目标时拒绝派遣。',[('exploration_ship.gd','func launch'),('exploration_ship.gd','func update')])
add('港口与探索飞船','采矿、负重与返航','每 3 秒采一格实际矿藏，每次 12 E；仅装载石、矿、岩浆晶；满载、缺电或无矿时返航。','速度=150/(1+载货/12)；航行约 2 E/s；可手动召回。','金矿中的金币不入货舱；不会复制已耗尽矿藏。主岛移动导致电量耗尽时以 15% 速度漂航返家；完好港口卸货。',[('exploration_ship.gd','func mine_once'),('exploration_ship.gd','func speed'),('exploration_ship.gd','func update')])
add('存档、读档与持久化','五个独立存档位','标题页读取；游戏中 F5 或左侧存档入口保存和读取。','user://saves/slot_1.fgs 至 slot_5.fgs；覆盖、读档分别确认。','读档会替换未保存进度；关闭窗口或退出时询问保存。',[('save_slots.gd','func render'),('main.gd','读取存档 · 继续旅程')])
add('存档、读档与持久化','保存范围与恢复','保存岛屿、资源、科技、作物、林木、加固投入、时间、商人、天气随机状态、航区变化与活动任务。','飞船、抓钩按航区坐标与岛序号重建引用。','读档不计算离线收益；保存面板打开时暂停模拟。',[('save_slots.gd','func snapshot'),('save_slots.gd','func load_slot')])
add('存档、读档与持久化','损坏校验与安全写入','校验版本和数据结构；先写临时文件再替换原档，失败时保留原文件。','空档、损坏或版本不兼容会拒绝读取。','拒绝读档时保持当前游戏；不是云同步或自动离线推进。',[('save_slots.gd','func validate'),('save_slots.gd','func save_slot'),('save_slots.gd','func load_slot')])
add('存档、读档与持久化','世界对象池与缓存','航区、外岛及地块使用有界复用池；只持久记录发生变化的航区；活动任务保留引用。','主岛采用坐标索引与绘制顺序缓存。','属于性能与持久化实现；400 格查询实验不等于完整游戏帧率承诺。',[('sector_pool.gd','func snapshot'),('README.md','航区、外岛与地块')])

suggestions = json.loads((HERE/'data/ui-suggestions.json').read_text(encoding='utf-8'))
groups = list(dict.fromkeys(r['group'] for r in rows))
for i,r in enumerate(rows):
    # Names are stable draft keys; numbering is display-only.
    r['key'] = r['group'] + '/' + r['name']
    r['id'] = f'{groups.index(r["group"])+1:02d}.{sum(x["group"]==r["group"] for x in rows[:i+1]):02d}'
    r['ui'] = suggestions.get(r['name'], suggestions.get(r['group'], '独立展示当前状态、操作条件与失败原因；数值改变前后并排比较。'))
    for ref in r['sources']:
        assert ref['line'] > 0, f'Missing source: {r["name"]}: {ref}'
assert len({r['key'] for r in rows}) == len(rows)
catalog = {'date':'2026-10-27','rows':rows,'groups':groups,
           'sourceHashes':{ref['path']:hashlib.sha256((ROOT/ref['path']).read_bytes()).hexdigest() for r in rows for ref in r['sources']}}
(HERE/'data/catalog.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=2),encoding='utf-8')
template=(HERE/'templates/planner.html').read_text(encoding='utf-8')
result=template.replace('/*__STYLE__*/',(HERE/'templates/planner.css').read_text(encoding='utf-8')).replace('/*__APP__*/',(HERE/'scripts/planner.js').read_text(encoding='utf-8')).replace('__CATALOG__',json.dumps(catalog,ensure_ascii=False).replace('</','<\\/'))
(HERE/'index.html').write_text(result,encoding='utf-8')
(HERE/'dist/index.html').write_text(result.replace('href="reviews/','href="../reviews/').replace('href="archive/','href="../archive/'),encoding='utf-8')
print(f'Built {len(rows)} rules in {len(groups)} groups; {len(catalog["sourceHashes"])} source files verified.')
