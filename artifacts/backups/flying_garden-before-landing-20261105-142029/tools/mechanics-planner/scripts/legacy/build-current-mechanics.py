"""Build the standalone, offline mechanics review from the current source snapshot."""
from pathlib import Path
from collections import Counter
import hashlib
import html
import json
import re

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
DATE = '2026-10-26'
OUT = HERE / f'现有机制修改表-{DATE}.html'
rows = []
counts = Counter()
groups = {}

def source(file, anchor):
    path = 'game/' + (file if '/' in file or file.endswith('.md') or file == 'project.godot' else 'scripts/' + file)
    if file == 'FUTURE_FEATURES.md': path = 'docs/guides/mechanics/' + file
    content = (ROOT / path).read_text(encoding='utf-8-sig')
    lines = content.splitlines()
    match = next((i + 1 for i, line in enumerate(lines) if anchor in line), None)
    if match is None:
        raise ValueError(f'Missing source anchor: {path}: {anchor}')
    return dict(path=path, line=match, symbol=anchor)

def add(group, name, rule, values='', limit='', refs=None, status='已实现'):
    if group not in groups:
        groups[group] = len(groups) + 1
    counts[group] += 1
    rows.append(dict(id=f'{groups[group]:02d}.{counts[group]:02d}', group=group, name=name,
                     rule=rule, values=values, limit=limit, status=status,
                     sources=[source(*ref) for ref in (refs or [])]))

M='main.gd'; D='island_development.gd'; R='development_rules.gd'; I='island_tiles.gd'
W='world_layout.gd'; S='movement_settings.gd'; T='tile_action_menu.gd'; E='weather_system.gd'
rules_text=(ROOT/'game/scripts/development_rules.gd').read_text(encoding='utf-8-sig')
def dictionary(name):
    start=rules_text.index('{',rules_text.index('const '+name+' ')); depth=0
    for i in range(start,len(rules_text)):
        if rules_text[i]=='{': depth+=1
        elif rules_text[i]=='}':
            depth-=1
            if depth==0:
                return json.loads(re.sub(r',\s*}', '}', rules_text[start:i+1]))
names=dictionary('RESOURCE_NAMES'); tech=dictionary('TECH'); costs=dictionary('BUILD_COSTS')
def money(cost, mult=1):
    return ' + '.join(f'{v*mult} {names[k]}' for k,v in cost.items())

g='开局与进程'
add(g,'开局岛屿','初始为 5×5 的 25 格岛；中心 3×3 是空农田，外圈分布草地、沙地、林木和矿石。仅自带 1 级储能室。','9 农田 / 8 草地 / 3 林木 / 3 沙地 / 2 矿石；储能室位于格坐标 (−1, −2)。','没有初始引擎、抓钩或能源工厂；所有科技从 0 级开始。',[(I,'static func initial_tiles'),(D,'func _init')])
add(g,'开局库存','金币、材料、种子及两种作物各自保存库存。','78 金；木 12；石 8；矿 6；岩浆晶 0；稻种 3；番茄种 2；水稻 0；番茄 0；能源 150/150 E。','“粮食 / food”实际使用水稻库存；番茄不能替代建造费用里的粮食。',[(M,'var coins'),(D,'var materials'),(D,'func stock')])
add(g,'游戏时钟','从第 1 天 08:00 开始，游戏分钟以真实时间的 5 倍推进；午夜增加天数。','1 真实秒 = 5 游戏分钟；完整一天 288 真实秒。','天数目前是显示与计时，没有昼夜专属产出或夜间机制。',[(M,'var day_minutes'),(M,'day_minutes +=')])
add(g,'面板与暂停','开发、科技、能源、交易面板和地块右键菜单打开时，暂停移动、天气、作物、自动农务、补能及游戏时钟。','流浪商人的到访与离开倒计时仍继续；天空地图打开时模拟继续。','动画仍播放；商人可能在浏览交易页期间离开。',[(M,'func _physics_process')])
add(g,'当前通关目标','同时满足条件后出现一次 Demo 目标完成提示。','当前金币 ≥200；累计收获 ≥2 次；累计岛内采集 ≥3 格。','无额外通关奖励、关卡切换或结束游戏逻辑。',[(M,'func _check_goal')])

g='地块与岛屿规模'
add(g,'地块单位','地块独立记录坐标、地形、设施、等级、耐久与采尽状态；地形按网格拼接。','实际地块 80×64 px；导航、抓钩和预警配置中的逻辑格 =32 px。','两种“格”不能直接混用：基础抓钩 10 逻辑格实际是 320 px。',[(I,'const CELL_SIZE'),(S,'var tile_size')])
add(g,'质量计算','岛屿质量为地形质量总和，每座设施再加 0.5。采集、合岛、建筑、剪裁后重新计算。','草地 1；农田 1；沙地 0.8；林木 1.3；矿石 1.6；岩浆 1.4；金矿 2.2。开局实算 27.0。','movement_settings.initial_mass=28 是能耗基准；初始化刷新后的实际岛重为 27，不是 28。',[(I,'static func mass'),(M,'func _refresh_island_shape'),(S,'var initial_mass')])
add(g,'玩家容量','正常玩家岛最多 100 格；常规成长目标为 81 格。','建议节点：25 →36 →49 →64 →81 →100。','节点不额外锁科技。调试构建可显式提高至 144；发布构建始终 100。', [('scale_rules.gd','const PLAYER_TILE_LIMIT'),('scale_rules.gd','static func player_limit')])
add(g,'容量拦截','抓钩命中、固定开始、合并提交均检查整座目标岛是否放得下。','超限整岛拒绝；保留原岛及其地块；剪裁与崩落释放容量。','不截断目标岛，不返还已消耗的抓钩和拖拽能源；商店岛交易不占容量。',[(M,'func _island_capacity_reason'),(M,'func _target_lock_reason'),(M,'func _begin_island_attachment'),(M,'func _finish_hook')])
add(g,'地块耐久','开局与新生成地块耐久为 100；碰撞、飓风可造成损伤。','引擎健康系数=max(0.25, hp/100)；作物健康生长系数同样最低 0.25。','当前耐久为 0 不会统一自动删除地块；碰撞崩落由另一套逻辑直接移除。',[(I,'static func initial_tiles'),(D,'func damage_cell'),(D,'func engine_power'),(M,'func _update_crops')])
add(g,'剪裁地块','研究岛屿剪裁后可抛弃地块，需要二次确认并保留四方向连通性。','不收资源费用；核心 (0,0)、带设施的格、造成断岛的格不能剪裁；至少保留 1 格。','抓钩作业时禁止剪裁；地形与未收获作物均不返还。',[(D,'func can_trim'),(D,'func trim'),(T,'if key == "trim":')])
add(g,'农田整平','空农田可恢复为资源已采尽的草地，可重新建造或开垦。','花费 2 金；移除农田记录并将耐久直接恢复到 100。','已有作物须先收获；当前整平会同时恢复受损空农田耐久，这是代码实际行为。',[(D,'func restore_farmland'),(R,'const RESTORE_FARM_COST')])

g='种植与自动农务'
add(g,'水稻','空且完好的农田使用 1 份稻种播种，成熟后点击收获。','基础成熟 45 秒；每格产水稻 1 +金币 2 +返还稻种 1。','实际生长速度受天气、农田耐久、积雪/飓风与林木影响；不消耗能源。',[(M,'func _work_plot'),(R,'const CROP_GROW_SECONDS'),(D,'func crop_yield')])
add(g,'番茄','空且完好的农田使用 1 份番茄种子播种，成熟后点击收获。','基础成熟 45 秒；每格产番茄 1 +金币 4 +返还番茄种子 1。','两种种子完全独立；收获返还原作物种子，不随当前工具选择改变。',[(M,'func _work_plot'),(R,'const TOMATO_HARVEST_COINS')])
add(g,'生长与成熟','农田逻辑为：空地 →生长中 →成熟；作物有 5 个视觉生长阶段。','每秒进度增加 =局部天气倍率 ×灾害额外系数 ×max(0.25,hp/100) ÷45。','生长中点击只显示进度；未设置过熟腐烂或库存保质期。受损农田不能重新播种。',[(M,'func _update_crops'),(M,'func _work_plot'),(M,'const CROP_STAGE_COUNT')])
add(g,'管理小屋作业','研究农务自动化 I 并建小屋后，每 6 秒扫描农田，先收获再补种。','同一个周期可收获成熟作物并立即补种；只管理无设施、耐久 100 的农田。','不采矿、伐木、修缮或建造；没有全岛 H/J 批量操作。',[(D,'func manage_farms'),(D,'func update'),(R,'const FARM_CYCLE_SECONDS'),(M,'func _unhandled_input')])
add(g,'小屋范围与重叠','以小屋格坐标为圆心，按直线距离覆盖农田；重叠范围只采用最近的有效小屋。','小屋 1/2/3 级半径为 2/3/4 格；距离相同按遍历顺序采用先找到的一座。','损坏小屋、暂停小屋不参与；升级需要农务科技达到对应等级。',[(D,'func farm_radius'),(D,'func farm_manager'),(D,'func upgrade')])
add(g,'小屋独立设置','右键每座小屋可切换水稻/番茄、暂停/恢复、升级、修缮和搬迁。','小屋新建时采用当前选中的作物；自动播种消耗对应种子。','缺种时等待；成熟作物按原作物发奖，随后按小屋设置补种。',[(D,'func build'),(D,'func manage_farms'),(T,'func activate')])

g='采集与勘探'
yield_names=dictionary('TERRAIN_NAMES'); yields=dictionary('YIELDS')
for key, value in yields.items():
    need='岛屿开拓 II' if key=='lava' else ('岛屿开拓 I' if key in ('rock','gold') else '无需科技')
    add(g,'采集'+yield_names[key],f'对岛内无设施且未采尽的{yield_names[key]}执行采集；{need}。',money(value),'开拓 III 时所有产物 ×2；采集后变为已采尽草地，不自动再生。',[(R,'const YIELDS'),(D,'func gather')])
add(g,'采集与再开发','采集不消耗能源或金币；资源不以独立漂浮包生成。','资源耗尽的地块可建造、开垦；林木扦插会重新生成可采集林木。','树木采掉立即失去防护；农田上的“采集”会转为收获成熟作物。',[(D,'func gather'),(D,'func build'),(W,'# All material')])
add(g,'野外岛屿勘探','B →勘探，点击上帝视角中雷达范围内的野外岛屿，可查看资源与参考估值。','距离需 ≤抓钩射程 +200 px；首次 8 金 +1 水稻；开拓 III 为 4 金 +1 水稻。','同一岛再次查看免费；报告按生成时的资源与当时采集倍率计算，不等于立刻获得资源。',[(D,'func click'),(D,'func survey')])
add(g,'勘探估值','资源总量按内部估价折算为金币供比较。','金币 1、木材 3、石材 2、矿物 5、岩浆晶 10、水稻 6、稻种 2、番茄种 4 金/份。','这是参考估值，不是商人实际买卖价；已生成报告不会随科技升级自动重新计算。',[(D,'func survey')])

g='建造、升级与修缮'
build_info={
 'power':('引擎室','动力工程 I；数量上限等于动力科技等级，最高 3 座。','提供推力，建筑等级及耐久影响效率。'),
 'water':('储能室','储能工程 I；未设置额外数量上限。','每级提供 75 E 基础容量，再受储能科技倍率影响。'),
 'grapple':('抓钩小屋','抓钩工程 I；全岛只能有 1 座。','启用抓钩，发射点随小屋位置变化，升级扩大射程。'),
 'energy':('能源工厂','能源自动化 I；全岛只能有 1 座。','不能直接升级建筑；转换效率取决于来源科技。'),
 'farm_hut':('自动化管理小屋','农务自动化 I；未设置额外数量上限。','每座独立设置作物和启停；建筑等级最高 3。'),
 'farm':('开垦农田','无需科技。','改为农田，增加一个空种植格。'),
 'tree':('林木扦插','空岛林业 I；仅可在无设施草地种植。','立即变为林木，耐久保持 100，资源状态重置为未采尽。')}
for key,cost in costs.items():
    name,need,effect=build_info[key]
    add(g,name,need+' '+effect,money(cost),'目标需完好；除林木仅限草地，其余需无设施的草地或沙地；无需先采尽草/沙。每座建筑占 1 格。' if key not in ('farm','tree') else '目标需耐久 100；建造立即完成。',[(R,'const BUILD_COSTS'),(D,'func build')])
add(g,'设施升级','引擎室、储能室、抓钩小屋、管理小屋可升级；能源工厂不可直接升级。','每次成本 =当前建筑等级 ×（20 金 +2 木 +1 矿）。1→2：20/2/1；2→3：40/4/2；3→4：60/6/3。','前三类上限=对应科技等级+1（最高 4）；管理小屋上限=农务科技等级（最高 3）。升级不会修复耐久。',[(D,'func upgrade_cost'),(D,'func upgrade')])
add(g,'设施搬迁','选原设施再选空草地/沙地，保留等级与小屋设置。','每次 5 金；目标耐久=min(原设施耐久,目标地块耐久)。','抓钩收回后才能搬迁；不是免费修缮。原地块保留原耐久、地形与采尽状态。',[(D,'func relocate')])
add(g,'农田修缮','无设施农田修缮后耐久恢复 100。','D=1−hp/100；费用=max(1,ceil(3D)) 金 +1 木。','只在受损时收费；不返还已毁作物或损失进度。',[(D,'func repair_cost'),(D,'func repair')])
add(g,'普通地块修缮','无设施、非农田地块按损伤程度收取修缮费。','基准 120 金 +18 木 +24 石 +6 矿；各项费用=ceil(基准×(0.25+0.75D))，D=缺失耐久比例。','每种材料均不超过基准量；修缮后 hp=100。',[(R,'const LAND_REPAIR_COST'),(D,'func repair_cost')])
add(g,'房屋修缮','有设施地块按该设施原建造成本计算；恢复耐久 100。','各项费用=ceil(原建造用量×(0.35+0.40D))，D=缺失耐久比例。','每项不超过原建造用量；使用基础建造成本，不累计升级费用。整数向上取整会使小额材料比例超过 75%。',[(D,'func repair_cost'),(D,'func repair')])

g='能源与燃料'
add(g,'容量公式','浮岛自带基础 75 E；每座储能室的每级提供 75 E；储能科技增加总容量。','容量=(75 +75×所有储能室等级之和)×(1+0.2×储能科技等级)。','容量减少时当前能源直接截断至新上限；容量增加不赠送能源。储能室耐久目前不影响容量。',[(D,'func sync')])
add(g,'机械耗能系数','移动、急停、抓钩能耗随有效质量和能耗优化科技缩放。','K=有效质量/28 ×(1−0.15×能耗优化等级)；优化 I/II/III 为 0.85/0.70/0.55。','当前惯性阻尼等级固定为 0，因此有效质量等于实际质量。碰撞扣能不使用 K。',[(M,'func _mass_energy_ratio'),(M,'func _effective_mass'),(D,'func efficiency')])
add(g,'补能开关与周期','R、顶栏能源按钮或右键能源工厂打开来源选择；只消耗手动选择的来源。','默认不选择；选源后下次模拟更新可立即处理一次，之后每 12 秒消耗 1 份。','必须有能源工厂及能源自动化；满能、缺料暂停；补货/耗能后按周期恢复。不会自动换燃料。',[(D,'func select_fuel'),(D,'func process_fuel'),(D,'func update')])
for key,name,vals,branch in [('rice','水稻','8 /15 /25 E','作物能源 I/II/III'),('tomato','番茄','20 /35 /55 E','作物能源 I/II/III'),('ore','矿物','18 /30 /45 E','矿物能源 I/II/III'),('magma','岩浆晶','60 E','地热转化 I')]:
    add(g,name+'补能',f'研究{branch}解锁对应转换效率；从{name}库存扣除 1 份。',vals+' /份','转换后能源=min(容量,当前能源+该份产能)；余量溢出不返还。',[(D,'func fuel_unlocked'),(D,'func fuel_energy'),(R,'const RICE_ENERGY_BY_LEVEL'),(M,'func _add_energy')])
add(g,'缺能行为','无能源无法产生推进力、发射抓钩或启动自动驾驶；种植和收获仍可操作。','负载抓钩扣不起当帧费用时悬停；补能后继续；自动驾驶低于 20 E 结束。','惯性仍会逐渐减速；能源工厂目前只检查是否存在，不按损伤停机或减效。',[(M,'func _apply_movement'),(M,'func _update_hook'),(D,'func process_fuel')])
add(g,'文档与运行值差异','当前实际补能是固定产能加法并封顶；“最后一份”不会因库存耗尽而额外填满容量。','旧 movement_settings 中 rice_energy=15、energy_crop_energy=35 未参与现行科技分级转换。','本表采用 development_rules 与 process_fuel 的实际规则；这里记录差异，未改游戏实现。',[(M,'func _add_energy'),(D,'func process_fuel'),(D,'func crop_energy'),(S,'var rice_energy')],status='实现差异')

g='飞行、急停与碰撞'
add(g,'手动驾驶','WASD /方向键持续施加推力；无引擎不能启航；手动输入接管自动驾驶并回到上帝视角。','加速度=总推力/有效质量；理论速度上限=总推力/(有效质量×0.15)。','方向归一化，斜向不会额外加速。',[(M,'func _physics_process'),(M,'func _apply_movement')])
add(g,'引擎总推力','累加各引擎建筑的输出，再乘动力工程增益。','总推力=240×Σ[(1+0.5×(建筑级−1))×max(0.25,hp/100)]×(1+0.3×动力科技级)。','同级引擎叠加；受损最多降至该建筑 25% 基础输出。',[(D,'func engine_power'),(M,'func _engine_thrust')])
add(g,'惯性与阻力','松键后被动制动，再施加指数阻力；急停使用更大制动力。','被动减速度=加速度×0.9；急停减速度=加速度×10；每帧速度乘 exp(−0.15×dt)。','质量越大加速度越低；没有已解锁的惯性阻尼升级分支。',[(M,'func _apply_movement'),(M,'func _effective_mass')])
add(g,'飞行耗能','速度大于 0.5 时计移动能耗，施加推力时叠加推力能耗，自动驾驶时再叠加。','移动 2 E/s +推力 3 E/s +自动驾驶 4 E/s；总和乘 K。','手动持续飞行通常 5K E/s；自动持续巡航通常 9K E/s。自动等待仍可能有附加耗能。',[(M,'func _apply_movement'),(S,'var moving_energy_per_second')])
add(g,'紧急制动','空格触发，先扣能，再急刹并损失未收获作物。','25K E；损失=min(8,ceil(未收获作物格数×30%))；操作眩晕 0.3 秒；工人减速 8 秒。','速度<1 不急停；不足费用拒绝；损失包含成熟未收获作物，按农田数组倒序移除。工人减速使固定速度减半。',[(M,'func _emergency_stop'),(M,'func _update_hook')])
add(g,'世界软边界','世界无硬边界；离出生点任一轴超过 ±2400 px 进入云海边缘。','75×32 px；对应 150×150 个导航逻辑格的方形范围，边缘速度上限 ×0.5。','是方形边界判定，不是半径 75 个实际地块。',[(M,'func _apply_movement'),(S,'var soft_boundary_tiles')])
add(g,'碰撞判定','双方实际占用的 80×64 地块矩形接触才发生碰撞；缺口、树冠、阴影不算实体。','法向撞击速度 ≥35 触发破坏；破坏冷却 2 秒。','低速或冷却中只分离；牵引中的目标跳过碰撞检查。',[(I,'static func contact'),(M,'func _check_collisions')])
add(g,'碰撞耗能与反弹','严重碰撞扣除能源、打断自动驾驶并产生分离和反弹。','扣能=min(当前能源,8+0.25×法向速度+0.5×对方质量)；位置分离玩家 40%、目标 60%；反弹系数 1.35。','扣费不受能耗优化缩放；损毁针对玩家岛，未对野外岛做对称地块破坏。',[(M,'func _check_collisions')])
add(g,'连锁崩落','按距离接触点由近到远直接移除 1–3 格；核心格不移除，随后波及一格耐久。','严重条件：质量比≥3 且较大质量≥35，或双方质量都≥45。严重且速度≥70：3 格；否则严重或速度≥105：2 格；其余 1 格。','波及伤害=clamp(0.35×速度+0.25×对方质量,10,70)；不按剪裁连通性校验，建筑和作物可随地块丢失。',[(D,'func collision_at'),(D,'func destroy_tile')])

g='抓钩与合岛'
add(g,'解锁与发射','动力工程 I →抓钩工程 I →建唯一抓钩小屋后，1/Q 选择，左键发射。','发射费用=8K×绞盘系数；发射点=小屋格中心偏移 (24,−12) px。','抓钩未回到待机不能再次发射；右键可提前收回，固定阶段不能取消。',[(M,'func _fire_hook'),(M,'func _hook_origin'),(M,'func _cancel_hook')])
add(g,'抓钩射程','射程由科技和建筑等级共同决定。','320 +96×(抓钩科技级−1)+48×(抓钩建筑级−1) px。绞盘系数=1−0.12×max(0,科技级−1)。','科技 I/II/III 绞盘系数 1/0.88/0.76；作用于发射与负载牵引费用。无小屋时射程为 0。',[(D,'func sync'),(D,'func hook_efficiency')])
add(g,'命中与空钩','伸出阶段以钩头是否进入目标地块扩张 4 px 的矩形判定命中。','伸出 525 px/s；空钩回收 640 px/s；到极限后下垂 0.6 秒，垂落 18 px/s。','命中前检查容量和对接科技；失败则回收。',[(M,'func _hook_hits_target'),(M,'func _update_hook'),(S,'var hook_extend_speed')])
add(g,'落空返能','仅伸至最大射程的自然落空会触发部分返还。','返还=max(0,本次发射已付能源−5K)。','右键提前收回、科技拒绝或容量拒绝不走此退款；旧 hook_miss_retract_time 配置未控制现行回收流程。',[(M,'func _update_hook'),(M,'func _cancel_hook'),(S,'var hook_miss_retract_time')])
add(g,'负载牵引','抓到岛后以岛屿质量降低回收速度，并持续扣能。','回收速度=640×0.5/目标质量；每秒费用=(4+0.15×目标质量)×K×绞盘系数。','不足当帧费用悬停；牵引中目标保持跨航区引用。',[(M,'func _update_hook'),(M,'func _update_world_stream')])
add(g,'对接等级','普通岛可直接固定；大型岛需岛屿对接 I；超级岛需 II。','商店岛最低需 I；若商店自身 size_class=2，当前抓钩门槛也会要求 II。','开贸易函数自身仅要求 I；这里区分商店实际抓钩门槛与交易函数条件。',[(M,'func _target_lock_reason'),(D,'func open_trade'),(W,'var shop :=')])
add(g,'固定与拼接','目标离主岛实际地块 ≤48 px 时进入固定；搜索共享边且不重叠的平移位置。','正常固定 2 秒；工人减速时按 0.5 倍速度推进。','没有旋转目标岛；合并保留地形/设施/耐久，刷新质量、镜头和容量。无施工小人但有进度条。',[(M,'func _begin_island_attachment'),(M,'func _finish_hook'),(M,'func _update_hook')])
add(g,'合岛后的资源','成功接入后野外目标关闭活跃状态；地块成为玩家岛的一部分。','当前局内离开航区再回来不会刷新已接入目标。','存档尚未实现，关闭后不能持久保留合岛结果。',[(M,'func _finish_hook'),(M,'func _update_world_stream'),('README.md','存档、完整教程')])

g='世界、雷达与导航'
add(g,'航区生成','世界按固定种子确定性生成，随玩家航区流式加载。','航区 640 px；种子 271828；活跃半径 5 航区（11×11）；满足出生避让条件的航区有 42% 概率生成一岛。','避开出生点 450 px 与引导岛 260 px；出生点相对 (450,−100) 固定放置普通林地岛。',[(W,'const SECTOR_SIZE'),(W,'static func make_sector'),(M,'func _update_world_stream')])
for size_class,label,radius in [(0,'普通',0),(1,'大型',2),(2,'超级',3)]:
    sizes=([3,4,3,4] if size_class==0 else [sum(abs(x)+abs(y)<=radius+1 and (x*7+y*11+v)%9!=0 for y in range(-radius,radius+1) for x in range(-radius,radius+1)) for v in range(4)])
    condition={'普通':'未抽中大型/超级的默认规格。','大型':'航区距离带 ≥2 且稀有度随机数 <0.16（先排除超级分支）。','超级':'航区距离带 ≥4 且稀有度随机数 <0.035。'}[label]
    add(g,label+'野外岛',condition,f'4 种形状变体的地块数：{ " / ".join(map(str,sizes)) } 格。','距离带按航区坐标向量长度；商店抽样会把规格至少提升为大型。',[(W,'var size_class :='),(I,'static func wild_tiles')])
add(g,'岛屿资源群系','林地、矿石、沙地、草甸、火山、金矿共 6 种，按固定随机序列选择。','林地按格奇偶分布树木；矿石岛全矿；火山/金矿岛中央列为特殊资源，其余矿石。','当前没有独立漂浮金币包、敌人、战斗或野外建筑经营。',[(W,'const BIOMES'),(I,'static func wild_tiles')])
add(g,'雷达可见范围','雷达之外的外岛与物资不绘制，天空地图用迷雾遮盖当前范围之外。','雷达 0/I/II/III：720 /1700 /3000 /5000 px。','按目标中心到玩家距离判定；不是永久探索解雾。航区活跃半径独立于雷达距离。',[(D,'func radar_range'),(M,'func _radar_visible'),(M,'func _draw_radar_fog')])
add(g,'天空地图','M 开关；左键标记目的地，Enter 自动启航；显示地形、天气区域、漂移方向和目的地连线。','地图比例 0.16；有效点击区域 916×446 px。','地图中手动方向输入置零，但作物、天气、惯性和自动驾驶仍继续。',[(M,'func _set_map_destination'),(M,'func _draw_sky_map_content'),(M,'func _physics_process')])
add(g,'自动驾驶条件','已设置目的地、有有效引擎且能源 ≥20 E 时可启动。','自动驾驶与预警布尔开关当前默认 true，不需另造导航小屋。','低于 20 E、发生碰撞、玩家方向输入或 Esc 接管会结束；不是已实现的独立导航建筑科技。',[(M,'var autopilot_unlocked'),(M,'func _start_autopilot'),(M,'func _apply_movement')])
add(g,'巡航与到达','自动驾驶速度上限为手动上限 60%，接近目标时被动制动。','到达：距离≤12 px 且速度<2；制动距离=v²/max(1,2×被动减速度)+18 px。','避障仅使用局部方向策略，没有全局寻路。',[(M,'func _autopilot_direction'),(S,'var autopilot_cruise_ratio')])
add(g,'避障与预警','前方障碍进入 128 px 范围尝试绕行，过近时等待；预警只对雷达内有碰撞趋势的岛生效。','避障前向点积>0.2；间距<28 px 等待；趋势计算未来≤6 秒、速度≥5 且接近速度>3；提示音间隔 1.2→0.2 秒。','预警粗判用包围范围；真正损伤仍使用占用地块。',[(M,'func _autopilot_direction'),(M,'func _has_collision_trend'),(M,'func _update_warning')])

g='天气与灾害'
growth={'sun':('晴天',1.55),'cloud':('阴天',0.75),'rain':('雨天',2.30),'storm':('雷暴',0.35),'snow':('雪天',0.50),'cyclone':('飓风',0.15)}
for key,(label,mult) in growth.items():
    effect={'sun':'促进生长并使场景偏暖。','cloud':'降低生长速度；可能孕育降水与灾害子区域。','rain':'大幅加速生长，有雨滴效果。','storm':'显著抑制生长，有雨与闪电，当前闪电没有直接伤害。','snow':'抑制生长，并可能为随机农田叠加积雪减速。','cyclone':'大幅抑制生长，并随机损伤农田与作物进度。'}[key]
    add(g,label,effect,f'基础生长倍率 ×{mult:g}；区域半径 '+('2400' if key=='sun' else '4100' if key=='cloud' else '2200')+' px。','晴朗无天气区域时倍率为 1；晴天增益区与无天气区域不同。' if key=='sun' else '天气预报、林木与农田耐久会进一步影响最终结果。',[(E,'const GROWTH'),(E,'static func regions'),(M,'func _update_weather_hazards')])
add(g,'天气生成与漂移','8000 px 天气网格，以种子 314159 和周期确定区域；每 0.25 秒刷新。','周期 240–320 秒；母区活跃 170–220 秒；70% 阴云，否则晴天；水平漂移 ±0.6、垂直 ±0.35 px/s。','相对母区出现 15–40 秒后开始子天气，提前 20–40 秒结束；子区中心偏移 (650,−300)，完全位于母云内。',[(E,'static func regions'),(M,'func _update_zones')])
add(g,'子天气概率与覆盖','阴云满足时段条件后，从同一随机数选择子天气。','飓风 14%；雷暴 20%；雪 18%；雨 48%。覆盖优先级：飓风>雷暴>雪>雨>阴>晴。','当前天气按整座玩家岛的中心点判定，不按每块地分别判断天气区域。',[(E,'var child_kind :='),(E,'const PRIORITY'),(M,'func _update_zones')])
add(g,'积雪','灾害计时到期随机选一块农田，赋予积雪状态。','雪区每 8 秒一次；被覆盖农田额外生长系数=1−0.45×灾害伤害系数。','不直接扣耐久；离开雪/飓风类区域后清除记录。',[(M,'func _update_weather_hazards'),(M,'func _plot_weather_penalty')])
add(g,'飓风破坏','随机一块农田扣耐久和作物进度；成熟作物也可被吹回生长状态。','首次受共享灾害计时影响，后续每 6 秒；扣耐久 28×灾害系数；扣进度 0.35×灾害系数；额外生长系数=1−0.65×灾害系数。','受击农田耐久耗尽时作物清空，但地块本身保留；空农田也可能被抽中。',[(M,'func _update_weather_hazards'),(M,'func _plot_weather_penalty')])
add(g,'天气预报增益','预报科技强化好天气收益，减轻坏天气惩罚。','基础倍率 b≥1：1+(b−1)×(1+0.1L)；b<1：1−(1−b)×(1−0.22L)，L=预报等级。','不是永久免灾；天气区域及地图预览本来就存在，研究主要改变数值。',[(D,'func weather_growth')])
add(g,'雷暴闪电与风','雷暴显示短闪电；树木和作物按天气风力摇摆。','闪电间隔 7–14 秒，亮 0.18 秒；风力：无天气 .12、晴 .10、阴 .20、雨 .34、雪 .25、雷暴 .65、飓风 1.6。','风力当前用于视觉弯曲，不额外施加浮岛漂移力。',[(M,'func _update_zones'),(M,'func _process'),(I,'static func wind_bend')])

g='林木防护'
add(g,'防护范围','半径 2 格内农田受林木保护，按格坐标直线距离计算。','天然林基础保护 15%；防护林工程 I/II/III：30% /45% /60%。','不要求先研究林业才享受已有天然林保护；林业只解锁主动扦插。',[(R,'const FOREST_RADIUS'),(R,'const FOREST_PROTECTION'),(D,'func forest_protection')])
add(g,'防护叠加与耐久','同一农田范围内多棵树只取保护最强的一棵。','实际保护=科技对应保护率×clamp(树耐久/100,0,1)。','受损降低，采集/剪裁/崩落后立即移除保护；不叠加多棵树减灾。',[(D,'func forest_protection')])
add(g,'灾害伤害下限','林木保护与天气预报按乘法共同减灾。','灾害系数=max(0.20,(1−0.18×预报等级)×(1−林木保护))。','始终保留至少 20% 灾害影响，用于积雪、飓风扣血与扣进度。',[(D,'func weather_damage_factor'),(M,'func _plot_weather_penalty')])
add(g,'严酷天气生长保护','林木只对雷暴、雪、飓风的低于 1 的天气倍率进一步修正。','修正=min(max(b,0.85),1−(1−b)×(1−保护率))，b=预报处理后的倍率。','不能恢复到正常天气；阴天没有这层林木生长修正。灾害额外减速和农田健康仍继续乘算。',[(M,'func _update_crops')])

g='商人与交易'
add(g,'流浪商人时序','首次到访、短暂停留、离开等待后循环到访；不占用岛上地块。','开局运行 45 秒后到访；停留 75 秒；离开 210 秒后再访。','浏览面板时倒计时继续；离开自动关闭交易，旧购买按钮不再生效。',[(M,'var merchant_arrival_left'),(M,'func _update_merchant'),(D,'func merchant_state_changed')])
add(g,'到访入口','到访时底部出现带倒计时的金色按钮，有轻微亮度变化与一次提示音。','普通双行按钮；开发/科技面板打开时缩成单行；购买与出售独立页面。','不显示常驻商人人物；商人未到时无常驻交易入口。', [('merchant_market.gd','func update'),(M,'func _update_merchant')])
add(g,'漂流商店岛','距出生航区距离带 ≥2 的已生成岛屿，有 4.5% 概率改为商店岛。','至少大型规格；对接后打开与流浪商人相同的交易页，不合并、不占玩家容量。','当前交易开启后没有距离维持或停留时限检查，直至关闭面板；商店岛不会被消耗。',[(W,'var shop :='),(M,'func _begin_island_attachment'),(D,'func can_trade')])
for resource,price in dictionary('MINERAL_BUY_PRICES').items():
    add(g,'购买'+names[resource],'流浪商人到访或已对接商店岛时购买。',f'{price} 金/份；按钮购买 1 或 5 份（{price*5} 金）。','金币不足禁用；没有单次到访商品限量。',[(R,'const MINERAL_BUY_PRICES'),('merchant_market.gd','func _render_buy'),(D,'func trade_buy_mineral')])
for name,rule,val in [('购买水稻种子','独立水稻种子商品。','4 金换 2 稻种'),('购买番茄种子','独立番茄种子商品。','8 金换 2 番茄种子'),('购买木材包','木材按包购买。','20 金换 8 木'),('旅行补给包','每包同时增加粮食与两类种子。','12 金换 水稻×4 +稻种×1 +番茄种×1')]:
    add(g,name,rule,val,'需要有效交易会话并有足够金币；使用相同商店规则。',[('merchant_market.gd','func _render_buy'),(D,'func trade_buy')])
add(g,'出售作物','收获奖励之外，还可以把库存作物卖给商人。','水稻 1 金/份；番茄 2 金/份；可出售 1 或 10 份。','只扣对应作物，不返还种子；库存不足禁止出售。',[('merchant_market.gd','func _render_sell'),(D,'func trade_sell_crop')])
add(g,'出售矿物','商人回收矿物，以固定一组交易。','3 矿物换 35 金。','石材、岩浆晶、木材和种子暂无出售按钮。',[(D,'func trade_sell_ore'),('merchant_market.gd','func _render_sell')])

g='科技树（全部 16 项）'
add(g,'研究通则','T 打开可视化科技树；满足前置、未满级且付得起费用后立即升级。','下一级费用=基础费用×3^(当前等级)；I/II/III 分别 ×1 /×3 /×9，所有材料均倍率增长。','研究等级和建筑等级分别提升；开局全部科技 0 级。',[(R,'static func research_cost'),(D,'func research'),(D,'func render_tech_tree')])
for key,item in tech.items():
    need='；'.join(f'{tech[n]["name"]} {l} 级' for n,l in item['needs'].items()) or '无'
    cost='；'.join(f'{level+1} 级：{money(item["cost"],3**level)}' for level in range(item['max']))
    effect=item['effect']
    if key=='hook': effect+='；科技 I/II/III 绞盘系数 1/0.88/0.76。'
    if key=='radar': effect='可见距离提升至 1700/3000/5000 px；地图已有大型/超级岛轮廓标识，未见独立稀有度识别开关。'
    add(g,item['name'],f'上限 {item["max"]} 级；前置：{need}。{effect}',cost,'费用按当前源配置自动展开；填写修改时可分别指定各级效果与费用。',[(R,f'"{key}": {{"name"'),(D,'func research')])

g='镜头、界面与操作'
add(g,'上帝视角','Tab/V 切换视角；上帝视角始终容纳全岛与高树、屋顶，自动随岛形变化取景。','默认缩放 .55；上限=min(1,880/视觉宽,440/视觉高)；缩小下限=min(.4,上限×.25)。','手动移动中速度>1 时不能切入微观；自动驾驶可切微观。',[(M,'func _god_zoom_limit'),(M,'func _adjust_zoom'),(M,'func _toggle_view')])
add(g,'微观视角','仅显示自己的岛；中键拖拽或靠近屏幕边缘平移，镜头中心限制在实际拥有地块上。','默认缩放 1.4，范围 1–2；边缘触发宽 12 px；平移速度 150/缩放 px/s。','凹形空隙不允许作为镜头中心；范围随合并和剪裁刷新。',[(M,'func _clamp_focus_offset'),(M,'func _update_focus_pan'),(M,'func _draw_hazards')])
add(g,'镜头平滑','上帝视角沿速度方向前瞻并平滑追踪；缩放按过渡速度更新。','前瞻 0.3 秒；平滑时间 0.15 秒；视角过渡设置 0.4 秒；滚轮每次目标缩放 ±0.1。','旧 focus_pan_limit=176 已被真实地块范围约束取代。',[(M,'func _update_camera'),(M,'func _adjust_zoom'),(S,'var camera_look_ahead_seconds')])
add(g,'地块右键菜单','按地块状态提供采集、播种、收获、开垦、建造、升级、搬迁、修缮、整平或剪裁。','展示价格与不能操作的原因；剪裁需确认；小屋可切作物/暂停，能源工厂可选燃料。','输入关闭右键菜单或切面板；费用报价来自同一套规则。',[(T,'func actions_for'),(T,'func quote'),(T,'func activate')])
add(g,'快捷键与工具','WASD/方向：驾驶；空格：急停；Tab/V：视角；M：地图；Enter：启航；B：开发；T：科技；R：燃料。','1/Q：抓钩；2/F：当前作物；底部选稻/番茄；鼠标左键工作，右键菜单/收钩/取消；Esc：关闭/接管。','已移除 H/J 全岛操作；键盘工具 use_tool 没有默认绑定。',[(M,'func _unhandled_input'),('project.godot','[input]')])
add(g,'顶部信息','单行 HUD 显示天数、时间、天气、生长增减益、灾害与持续时间，以及资源和操作入口。','地块/容量、质量、房屋、金币、木材、石材、矿物、岩浆、能源、水稻、番茄、两种种子。','悬停提供完整库存；农田悬停只高亮，不再弹种植说明卡。',[(M,'func _build_hud'),(M,'func _update_hud'),(M,'func _update_context_card')])
add(g,'林木透明与范围提示','鼠标移入树冠遮挡区域时树木透明，避免遮挡地块；悬停管理小屋或开菜单显示范围。','树冠透明度 26%，命中范围随风摆；点击地块不被树冠阻断。','管理范围按实际圆形格距离显示。',[(I,'static func tree_hover_alpha'),(M,'func _draw_management_range')])
add(g,'像素素材与动画','统一像素地形、作物、树木与设施；相邻地块遮挡重复内沿，保留外侧土石层和农田田埂。','地块 80×64 px；树高 110 px；作物成熟约 30–32 px；烟团上升消散，储能灯/引擎轮动态。','岛影按实际格轮廓更新；岛上无常驻人物、商人或施工小人。',[('README.md','地块逻辑独立'),('README.md','岛上不显示'),(M,'func _draw_chimney_smoke'),(I,'static func draw_shadow')])

g='未实现与设计预留'
add(g,'存档与读档','当前局状态在内存内维护，未实现正式保存、读档或离线收益。','','本条为待实现内容，不能视作现有功能。',[('README.md','存档、完整教程')],status='未实现')
add(g,'完整教程与移动端','已有开场介绍、帮助和操作提示；完整分步教程与移动端操作仍待接入。','','目前操作围绕键盘和鼠标。',[('README.md','存档、完整教程'),(M,'func _build_intro')],status='未实现')
add(g,'军队与超级岛战斗','计划增加军队培养、更大超级岛、敌军与头领，以及高额战斗奖励。','奖励方向：岩浆矿、矿物、金币；岩浆矿与当前岩浆晶的关系待定。','尚无战斗系统；现有“超级岛”仍是可采集合并的资源岛。',[('FUTURE_FEATURES.md','玩家可以培养军队')],status='未实现')
add(g,'战斗地形预算','统一配置仅记录未来场景预算。','总地形 160 格含玩家；建议战区 49–81 格，实际≤160−玩家格数。玩家 100 格时可用 60；81 格时可用 79。','不是已实现的世界限制，不是帧率保证；不能用隐藏仍有碰撞的岛屿规避预算。',[('scale_rules.gd','const COMBAT_SCENE_TILE_BUDGET'),('FUTURE_FEATURES.md','单场战斗总地形')],status='设计预留')
add(g,'军队与单位预算','未来目标区分活跃战斗单位和数据名册。','普通活跃 30–50；峰值 80（敌我与头领合计）；头领 1–3；名册最多 500，初期内容≤200。','尚未进行完整战斗联合压力测试；未上场人员只计划保存数据。',[('scale_rules.gd','const COMBAT_NORMAL_UNIT_BUDGET'),('FUTURE_FEATURES.md','普通活跃战斗单位')],status='设计预留')
add(g,'遗留与未接入逻辑','代码仍保留惯性阻尼变量、独立漂浮物回收分支及部分旧配置。','惯性阻尼等级默认 0、无升级入口；世界生成只返回岛，不生成独立漂浮物。','不把遗留回收奖励、7 秒刷新或未绑定工具热键当作当前可玩机制。',[(M,'var inertia_damping_level'),(M,'func _finish_hook'),(W,'return {"hazards"')],status='设计预留')

def esc(s): return html.escape(str(s), quote=True)

def row_html(r):
    sources=''.join(f'<a href="../../{esc(s["path"])}" target="_blank" rel="noopener">{esc(s["path"])}:{s["line"]}</a>' for s in r['sources'])
    return f'''<tr id="rule-{r['id']}" data-id="{r['id']}">
      <th scope="row"><span class="rule-id">{r['id']}</span><span class="group">{esc(r['group'])}</span><span class="name">{esc(r['name'])}</span><span class="badge {'future' if r['status']!='已实现' else ''}">{esc(r['status'])}</span></th>
      <td><p>{esc(r['rule'])}</p>{f'<p class="numbers">{esc(r["values"])}</p>' if r['values'] else ''}<p class="limit">{esc(r['limit'])}</p><details class="sources"><summary>代码依据 · {len(r['sources'])} 处</summary>{sources}</details></td>
      <td class="editor"><label for="request-{r['id']}">修改方案</label><textarea id="request-{r['id']}" data-field="request" placeholder="填写你希望改成的规则或数值……" rows="3"></textarea><div class="row-options"><select data-field="decision" aria-label="{r['id']} 处理方式"><option>未决定</option><option>修改</option><option>保留</option><option>删除</option></select><select data-field="priority" aria-label="{r['id']} 修改优先级"><option>普通</option><option>优先</option><option>以后再说</option></select></div><details class="acceptance"><summary>验收要求 / 补充说明</summary><label class="sr-only" for="acceptance-{r['id']}">验收要求</label><textarea id="acceptance-{r['id']}" data-field="acceptance" rows="2" placeholder="改完后应达到什么效果？"></textarea></details><div class="print-review"></div></td></tr>'''

manifest={}
for row in rows:
    for ref in row['sources']:
        path=ref['path']
        manifest[path]=hashlib.sha256((ROOT/path).read_bytes()).hexdigest()
data=dict(schema=1,auditDate=DATE,rows=rows,sourceHashes=manifest)
template=(HERE/'mechanics-review-template.html').read_text(encoding='utf-8')
result=(template.replace('__AUDIT_DATE__',DATE)
        .replace('__ROWS__','\n'.join(row_html(r) for r in rows))
        .replace('__DATA__',json.dumps(data,ensure_ascii=False).replace('<','\\u003c'))
        .replace('__ROW_COUNT__',str(len(rows)))
        .replace('__GROUP_COUNT__',str(len(groups))))
OUT.write_text(result,encoding='utf-8')
print(json.dumps({'output':str(OUT),'rows':len(rows),'groups':len(groups),'sources':len(manifest)},ensure_ascii=False))
