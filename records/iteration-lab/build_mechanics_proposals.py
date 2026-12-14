"""Create the offline proposal sheet; reuse the project's review UI."""
from pathlib import Path
import json, re, html, hashlib

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'artifacts/reports'
OUT.mkdir(parents=True, exist_ok=True)
DATE = '2026-10-30'
rows, reviews = [], {}
groups = []

def add(group, name, rule, proposal, acceptance, ref, priority='普通', status='已实现', values=''):
    if group not in groups: groups.append(group)
    rid = f'{groups.index(group)+1:02d}.{sum(r["group"]==group for r in rows)+1:02d}'
    sources = []
    for item in ref.split(';'):
        file, anchor = item.split('#', 1)
        path = 'game/' + (file if '/' in file or file.endswith('.md') else 'scripts/' + file)
        lines = (ROOT/path).read_text(encoding='utf-8-sig').splitlines()
        line = next((i+1 for i, s in enumerate(lines) if anchor in s), None)
        assert line, (name, path, anchor)
        sources.append(dict(path=path, line=line, symbol=anchor))
    rows.append(dict(id=rid, group=group, name=name, rule=rule, values=values,
                     limit='右栏为待评审提议，不代表已修改或已获批准。', status=status, sources=sources))
    reviews[rid] = dict(request=proposal, acceptance=acceptance, decision='未决定', priority=priority)

# Reviewed against the current call paths, rather than the archived review sheet.
DATA = '''开局与节奏|初始岛与资源|25 格、9 农田，仅自带储能室；78 金、12 木、8 石、6 矿、稻种 3、番茄种 2、150 E；尚无引擎或抓钩。|优先补一条可关闭的新手引导：播种→采集→动力→能源→抓钩。先验证资源能走通，不直接增加开局资源。|新档不靠随机商人购买，能建成引擎与能源工厂；每步只展示当前需要的操作。|main.gd#var coins;island_tiles.gd#static func initial_tiles|优先
开局与节奏|自由建设目标|没有强制通关条件，玩家自行经营与扩岛。|保留自由建设；提供可忽略的成长记录，采用 25→36→49→64→81→100 格作为提示节点，不增加通关门槛。|不完成记录也能继续研究、扩岛和存档；不发放可反复领取的重复奖励。|README.md#游戏采用自由建设模式|普通
开局与节奏|时间与昼夜|从第 1 天 08:00 开始；1 秒推进 5 游戏分钟；18:00–06:00 作物额外乘 0.8。|先保留时长和倍率，在作物详情拆出天气、夜间和健康三个影响项，让玩家能解释剩余时间。|同一作物白天、夜间、受损三种场景展示值与实际增长一致。|main.gd#day_minutes +=;main.gd#func _night_growth|普通
开局与节奏|面板暂停差异|地图、存档暂停模拟及商人计时；开发、科技、交易和地块菜单暂停主要模拟，但商人倒计时继续。|优先统一可感知的暂停规则：建议所有阻断世界操作的面板都暂停商人计时，并明确显示暂停；此项是待确认的行为变更。|开关每类面板检查时间、位移、作物、商人、飞船；关闭后无补算跳变。|main.gd#func _physics_process;navigation_view.gd#func paused|优先
移动与镜头|质量与推力|质量由实际地形及设施累计；引擎数量、等级、耐久与动力科技影响推力。|保留质量驱动惯性；在引擎详情显示当前总质量、总推力和预计制动距离，先测手感再改参数。|同推力下重岛加速更慢；受损引擎修复前后说明与实际一致。|main.gd#func _effective_mass;main.gd#func _engine_thrust;island_tiles.gd#static func mass|普通
移动与镜头|被动制动与急停|松键被动减速；空格消耗 25 E，损失 30% 且最多 8 份未收获作物，并触发短暂影响。|保留现有急停代价，帮助页明确损失；建议增加按住空格只触发一次的验证，避免连续扣费误解。|低能源时急停失败不扣作物；单次按压不产生多次费用；成熟与生长中作物损失一致可解释。|main.gd#func _emergency_stop;main.gd#func _apply_movement|优先
移动与镜头|玩家缩放与平移|现实视角滚轮向上拉近，向下至默认视野；天空地图单独缩放；镜头受岛形约束。|保留用户已确认的缩放边界；补验证超宽、细长、非对称岛和窗口比例变化，必要时只修镜头夹紧。|100 格非对称岛可查看所有地块；关闭地图恢复原缩放；无边缘抖动。|main.gd#func _adjust_zoom;main.gd#func _clamp_god_camera|优先
移动与镜头|云海软边界|无硬墙；越过以出生点为基准的软边界后速度降低为 50%。|保留软边界，在地图上显示边缘范围和减速原因；不要增加传送或隐形墙。|出入边界时提示与速度系数同步，返回后恢复。|main.gd#func _apply_movement;data/movement_settings.tres#soft_boundary_speed_ratio|普通
移动与镜头|地图标记与手动导航|M 打开暂停地图；WASD 平移、滚轮以鼠标为中心缩放；标记只提供方向，不自动驾驶。|保持手动导航与已移除的上帝视角入口；清理帮助文字和旧自动导航配置的歧义，先确认存档兼容再删字段。|地图标记、回车、Tab/V 不会启动自动驾驶或恢复旧视角。|navigation_view.gd#func _input;main.gd#func _start_autopilot|优先
移动与镜头|接近预警与碰撞|预警基于接近趋势；真正碰撞使用实际占用地块，法向撞击速度达到 35 才造成损毁。|保留真实地块碰撞，增加可解释的危险方向反馈；先记录误报率再调预警阈值。|凹岛缺口、树冠、阴影不碰撞；远离中的岛不报警；高低速接触分别验收。|main.gd#func _has_collision_trend;main.gd#func _check_collisions|优先
地块与扩岛|容量与合岛原子性|正式上限 100 格，常规目标 81 格；抓钩命中、固定、合并各阶段检查容量；超限整岛拒绝。|保持整岛拒绝；瞄准时显示目标格数和合并后用量，把失败原因提前到发射前。|99+2 拒绝且外岛不消失；98+2 成功；商店岛不占容量。|main.gd#func _island_capacity_reason;scale_rules.gd#const PLAYER_TILE_LIMIT|优先
地块与扩岛|耐久与连锁崩落|基础耐久 100，加固可到 400；高速碰撞可造成连锁崩落，核心受保护。|将接触损伤、连锁崩落和断开地块的后果写入详情；先补防丢资源验证，不直接减轻伤害。|核心存留；建筑、作物和加固投入随被毁地块同步处理；不留下孤立任务引用。|island_development.gd#func collision_at;island_development.gd#func destroy_tile|优先
地块与扩岛|剪裁与回收|剪裁/回收花费 2 金+1 木；不能移除核心、带设施或导致断岛的格；回收按实际加固投入返还。|统一确认面板：显示将失去的作物、费用和实际返还；默认不增加可撤销玩法。|取消零扣费；执行只结算一次；返还不超过历史投入。|island_development.gd#func can_trim;land_systems.gd#func recycle|普通
地块与扩岛|加固费用曲线|15 次加固，每次耐久上限 +20；首次 2 金+1 石，每级费用翻倍；5 级科技每级解锁 3 次。|后期费用增长很陡，建议先用实际经营数据测 6/9/12/15 级回本与达成时间，再决定是否分段增长。|列出完整累计费用；不得因费用公式变更抹去旧存档实际投入及回收依据。|land_systems.gd#func reinforce;development_rules.gd#static func reinforcement_cost|普通
地块与扩岛|整岛布局与预设|核心固定、连通、港口在外围；3 个预设；应用费为基础 500 金/60 木/80 石/20 矿，再按每格加 40/4/6/2。|先把移动格数、费用和失败地块高亮完整展示；费用是否降低由一次 25 格和一次 81 格重排测算后决定。|取消免费、无变化免费；抓钩作业/飞船出航不能应用；作物进度、耐久随地块移动。|island_layout.gd#func quote;island_layout.gd#func validate_layout;island_layout.gd#func apply|优先
地块与扩岛|预设失效与外岛重叠|预设依赖地块身份；增减格数后旧方案可能失效；布局不能与外岛重叠。|说明失效原因并保留旧方案供查看，不自动删除；应用前再次验证资源、连通、任务和碰撞。|读档后预设正确绑定；失效方案不能造成部分应用或部分扣费。|island_layout.gd#func load_preset;island_layout.gd#func placement_reason|普通
农务与种子|水稻与番茄|两者基础成熟 45 秒，每格 1 份作物并返还对应种子；水稻给 2 金，番茄给 4 金。|先保留产量；突出水稻用于粮食费用、番茄用于高效补能的分工，记录单位时间收益再调价格。|不能因切换工具改变已种作物的收获类型；不重复返种。|main.gd#func _work_plot;development_rules.gd#const CROP_GROW_SECONDS|优先
农务与种子|种子独立库存与断供|稻种和番茄种子独立；播种扣对应种子；草地/树木可产种子，商人可出售。|缺种提示直接指出可用来源；先验证全部种子和金币耗尽后是否仍有可恢复路径，再决定是否增加一次性救济。|独立种子不串用；补种失败不扣其他库存；救济若新增不能刷取。|main.gd#func seed_stock;island_development.gd#func gather|优先
农务与种子|生长、成熟与灾害进度|空地→生长→成熟；生长受天气、健康、夜间和灾害修正；没有过熟腐烂机制。|保留无腐烂；详情显示预计成熟时间和限制来源；灾害导致倒退时给短提示而非新增惩罚。|ETA 使用同一生长公式；成熟后暂停生长；进度在合法范围内。|main.gd#func _update_crops;main.gd#func _crop_seconds_left|普通
农务与种子|管理小屋循环|每 6 秒收获并补种覆盖内完好农田；半径 2/3/4 格；不采矿、修缮或伐木。|保持职责范围；列出暂停、受损、缺种和超范围的具体原因，增加当前管理格数。|一次周期内每格只结算一次；手动与自动收获同帧不重复发奖。|island_development.gd#func manage_farms;development_rules.gd#const FARM_RADII|优先
农务与种子|小屋重叠区|两座及以上有效小屋覆盖时默认补种水稻；缺稻种会等待，现有作物先正常收获。|先高亮重叠区并说明默认水稻；若体验测试仍易误种，再提议按玩家显式优先小屋分配，暂不改变现行规则。|暂停或受损小屋不参与重叠；多屋不会重复发奖；不偷偷改种生长中作物。|island_development.gd#func farm_assignment|普通
农务与种子|农田整平与修缮|空农田可花 2 金恢复草地；受损农田不能播种；不同类别修缮费用不同。|优先检查整平恢复耐久与修缮的成本关系；建议受损空田先修缮或整平保留原耐久，避免廉价绕过修缮。|完好/受损、空田/有作物四种组合明确；旧作物不丢失；取消不扣费。|island_development.gd#func restore_farmland;island_development.gd#func repair_cost|优先
资源与经济|勘探|勘探与岛屿资源信息相连，高等级开拓影响费用。|在 E 岛屿详情中明确“已知”“勘探后可知”与花费；避免重复付费获取同一信息。|同一岛重复操作不错误收费；离开雷达和岛屿失效时关闭过时详情。|island_development.gd#func survey|普通
资源与经济|科技费用增长|科技各级成本按基础 ×3^当前等级，材料与金币同步增长。|保留统一报价来源；在科技卡显示本级和累计达成成本，重点测高等级与港口链条，不统一随意打折。|显示与扣费一致；缺任何一种材料都零扣费；满级不可重复研究。|development_rules.gd#static func research_cost;island_development.gd#func research|优先
资源与经济|建筑升级与搬迁|设施升级受科技等级约束；搬迁保留等级与设置，耐久不通过搬迁免费恢复。|展示升级收益与总费用；搬迁前后耐久并排，保留唯一建筑与地块限制。|升级不免费修复；搬迁失败原设施保留；小屋配置和港口任务不丢失。|island_development.gd#func upgrade;island_development.gd#func relocate|普通
资源与经济|修缮费用|普通地块修缮基准最高 120 金/18 木/24 石/6 矿；建筑按原建造费用和损伤比例计费。|建议先消除轻伤最低收费过高的体验：比较按缺失耐久线性收费的方案，保留建筑类别差异；参数先测算。|1 点轻伤、半血和濒毁的报价单调递增；满血不收费；费用和恢复量一致。|island_development.gd#func repair_cost;island_development.gd#func repair|优先
能源系统|来源选择与自动补能|默认不选择；能源工厂每 12 秒只消耗手选来源 1 份；满能/缺料停机，不自动换燃料。|保持显式选择；显示当前每份能量、预计可维持时间和停机原因，禁止自动烧掉其他库存。|选择不选择立即停；补货恢复；未解锁来源不能选；满能不消耗。|island_development.gd#func select_fuel;island_development.gd#func process_fuel|优先
能源系统|转化效率与尾部溢出|水稻 8/15/25 E，番茄 20/35/55 E，矿物 36/60/90 E，岩浆晶 120 E；容量限制可能截掉最后一份收益。|先显示“本次实际获得/溢出”；是否等待足够空余容量需单独决定，避免改变玩家期待的即时补能。|接近满能只消耗一份；实际增加不超过容量；不同来源不串用。|development_rules.gd#const RICE_ENERGY_BY_LEVEL;island_development.gd#func process_fuel|普通
能源系统|储能与航行消耗|容量来自基础储量、储能室等级和科技；移动、推力、抓钩等消耗能源，机械效率降低部分消耗。|增加各用途消耗明细，分清持续航行、牵引和飞船充电；先验证零能源可恢复路径。|容量变小时能量不越界；零能量仍可种植收获；无能源生成漏洞。|island_development.gd#func sync;main.gd#func _consume_energy|优先
抓钩与世界|抓钩状态与费用|研究并建抓钩小屋后才能发射；包含伸出、回收、拖曳、固定与合并；射程受科技和设施等级影响。|目标锁定前展示射程、容量和对接条件；分清发射失败、落空和主动撤回的费用。|每种状态取消和读档后可恢复；目标不被复制或悬空占用；费用只结算一次。|main.gd#func _fire_hook;main.gd#func _update_hook|优先
抓钩与世界|合岛、商店对接|小岛可拖回并固定；大型、超级和商店需要对接科技；商店只交易。|固定前显示接入位置与新增格数，失败原因就地反馈；不自动截断岛屿、不新增对接特效。|合并无重叠且连通；超限恢复目标；商店不增加地块或改变矿藏。|main.gd#func _begin_island_attachment;main.gd#func _finish_hook|优先
抓钩与世界|航区生成与稀有度|640 px 航区确定性生成；普通岛密度 0.42，大型/超级岛和商店更稀有。|先记录获得首批矿物与首次大型岛的航行时间；若空窗过长只调整分布，保持种子和已探索世界兼容。|同种子重复生成一致；离开再回来不刷出已采集或已合并资源。|world_layout.gd#static func make_sector;sector_pool.gd#func snapshot|普通
抓钩与世界|雷达与信息层级|雷达范围随等级为 720/1700/3000/5000 px；E 主动观察外岛；天空地图悬停约 0.55 秒显示信息。|明确雷达边缘和未知状态；保留 E 主动展开，避免恢复自动弹窗遮挡驾驶。|雷达外目标不可凭缓存继续交互；面板关闭条件一致。|island_development.gd#func radar_range;navigation_view.gd#func hover_at|普通
天气与林业|天气区域生成|天气网格 8000 px，母云和子天气缓慢漂移；晴天增益区与无天气区不同。|地图说明区域剩余时间、漂移方向和判定依据；先保留区域规模，不引入新灾种。|子天气在母区内；同时间和种子结果一致；边缘切换无错误叠加。|weather_system.gd#static func regions|普通
天气与林业|天气覆盖优先级|飓风>雷暴>雪>雨>阴>晴；当前按玩家岛位置选主天气，不是逐地块天气。|先在说明中明确整岛判定；逐地块天气只作为后续设计，需先决定跨区大岛的策略成本。|重叠区域总取最高优先级；地图显示与实际效果一致。|weather_system.gd#const PRIORITY;main.gd#func _update_zones|普通
天气与林业|积雪和飓风损伤|雪影响随机农田增长；飓风扣农田耐久与作物进度；成熟作物可能倒退，耐久耗尽会毁作物。|增加受灾地块短暂标记和损失说明；保持防护计算，不额外加入闪电直接伤害。|同一随机种子可复现损失；成熟倒退和清空正确；防护不导致负伤害。|main.gd#func _update_weather_hazards|优先
天气与林业|种树与成长|3 木+1 粮食扦插，基础 180 秒；生命上限分阶段 25/45/70/100，灾害可伤树。|展示成熟倒计时与当前防护比例；受损树长大不应抹除伤害，死亡留下可重种土地。|种树成本和库存一致；成长/修缮/死亡/读档后状态一致。|land_systems.gd#func update_trees;development_rules.gd#static func tree_max_hp|普通
天气与林业|林木与预报防护|树木保护半径 2 格，多棵取最强；基础 15%，科技 30/45/60%；与天气预报共同作用仍保留至少 20% 灾害损伤。|保留不叠到免灾；提供可查看的保护范围和实际减伤值，避免让装饰范围误导保护范围。|幼树、损伤、死亡和移除即时影响保护；多树不重复叠加。|island_development.gd#func forest_protection;development_rules.gd#const FOREST_PROTECTION|普通
交易与库存|商人时序|首次 45 秒到访，停留 75 秒，离开 210 秒后再访；离开时交易关闭。|与暂停规则一起处理；保留稀缺到访，但最后 10 秒给一次清晰提示，不每秒打断。|到访音只响一次；离开后的旧按钮不能交易；读档不重置为立即到访。|main.gd#func _update_merchant|优先
交易与库存|购买、出售与应急补给|矿产买价石10、矿35、岩浆90；水稻卖1、番茄卖2；可买种子/补给，矿物可回收。|保留应急高价；每次交易同时展示单价、数量和总额，并提供买卖价差说明，先验证无套利。|库存或金币不足零扣费；到访结束与点击同帧不能越权交易；不出现负库存。|island_development.gd#func trade_buy;island_development.gd#func trade_sell_crop;development_rules.gd#const MINERAL_BUY_PRICES|优先
港口与探索飞船|解锁链与总投入|港口研究10000金、建造12000金；飞船研究20000金、建造25000金，合计67000金，另有材料及前置科技费用。|优先测回本：统计从新档到首航、每次净收益及回本航次，再决定分阶段降低成本或提高单航收益；不先拍定倍率。|报告包含前置链总价、能源机会成本、满载矿岛往返与实际可采资源，不能只比金币。|development_rules.gd#const SHIP_BUILD_COST;development_rules.gd#"harbor": {"name"|优先
港口与探索飞船|港口位置与唯一性|港口只可建在外围草地/沙地；唯一港口、唯一飞船；当前是代码绘制的简易占位造型。|建议单独立项替换港口与飞船美术，先确认视角、尺寸和停泊锚点；本提议不生成或修改素材。|通过实际游戏停泊/出航截图确认；其他建筑、烟雾、灯光保持不变。|exploration_ship.gd#func harbor;main.gd#func _draw_harbor;exploration_ship.gd#func draw_ship|普通
港口与探索飞船|充电与主岛保底能源|停泊每秒转移主岛25 E；飞船需满500 E才能出航，初始主岛容量150 E不足一次充满。|建议增加玩家可设置的最低主岛保留能源，默认值待测；先明确充电方向和所需补能周期。|主岛不能被充电扣到负值；暂停和港口受损时不充；保留额度不造成假满电。|exploration_ship.gd#func update;exploration_ship.gd#func launch_reason|优先
港口与探索飞船|自动选矿与派遣|满能后选择雷达内2000 px范围最近可采矿岛；无目标拒绝出航。|保留自动最近目标，同时在派遣前显示目标、距离和预计可装资源；先不加复杂航线编辑器。|排除失效、牵引中和商店岛；无目标不耗电；目标被主岛合并时能安全返航。|exploration_ship.gd#func deposits;exploration_ship.gd#func launch|优先
港口与探索飞船|载重与采矿收益|货舱24；速度150/(1+载货/12)；每3秒采一格耗12 E；只装石/矿/岩浆，金矿金币不入舱。|优先决定金矿金币处理：建议明确不采金币或计入独立收益，避免消耗金矿却让玩家误认为金币丢失；载重公式先保留。|矿格只消耗一次；货舱不超限；矿物类型与实际奖励匹配。|exploration_ship.gd#func mine_once;exploration_ship.gd#func speed|优先
港口与探索飞船|返航、移动母港与卸货|满载、低电或无矿会返航；主岛移动可能耗尽飞船电量，随后以15%速度漂航回家；完好港口卸货。|显示返航预计时间与母港风险；先验证移港、港口损毁和目标失效的恢复路径，不增加飞船永久丢失惩罚。|中途读档、主岛高速远离、港口受损时不丢货、不重复卸货、无死循环。|exploration_ship.gd#func recall;exploration_ship.gd#func update;exploration_ship.gd#func restore|优先
界面与视觉反馈|工具栏、开发与科技界面|左侧纯图标工具栏；开发三列短名称；科技分六类、节点悬停或点击查看；大面板需主动打开。|保持现有入口与用户确认的纯图标约定；快捷键和说明集中到帮助页，改善键盘焦点与可读性。|1152×648和缩放下无溢出；键盘可关闭面板；不可用项明确原因。|README.md#功能入口统一;development_ui.gd#extends;technology_tree_ui.gd#extends|普通
界面与视觉反馈|岛屿Y排序与交互|主岛和外岛按地块包围盒中心Y整体排序；岛内保持原绘制；相同Y有稳定顺序。|保留此次排序；重点补移动穿越、凹形和大岛视觉测试，再判断是否需要更细遮挡，避免立刻改成全地块混排。|上下位置互换后遮挡正确；同Y不闪烁；绘制排序不修改碰撞/抓钩数组索引。|main.gd#func _island_draw_order;tests/island_y_sort_test.gd#func run|优先
界面与视觉反馈|树冠透视与已确认动画|树冠悬停降透明；树木/作物随风摇摆；动力轮、烟囱、能源界面使用现有动画。|保持已有素材与特效；后续修改必须逐部件任务单和实际绘制预览，不顺带增灯、烟雾或机械运动。|授权范围外像素不变；透明树冠不阻挡地块点击；动效关闭方案若新增需单独确认。|island_tiles.gd#static func draw_decor;README.md#鼠标移入树冠|普通
存档与性能|五个存档位与安全写入|保存地块、资源、科技、世界变化、活动抓钩和飞船等；读档不计算离线收益；写入有校验与临时文件流程。|优先补最近一次有效备份与错误说明；如改变机制，显式迁移版本，绝不静默丢弃玩家进度。|中断写入、损坏数据、旧版本、飞船途中读档均有明确结果；失败不替换当前游戏。|save_slots.gd#func validate;save_slots.gd#func save_slot;save_slots.gd#func load_slot|优先
存档与性能|世界持久化与对象池|只持久记录改动航区；活动任务保留目标引用；地块索引和绘制缓存改善开销。|先跑长时间跨区与反复读档压力场景，记录内存及对象数；缓存优化必须与真实世界状态一致。|采尽/合并岛不重生；回收对象不污染新航区；活跃飞船目标不会被释放。|sector_pool.gd#func snapshot;main.gd#func _update_world_stream|优先
存档与性能|容量与性能承诺|100 格正式容量；400/1000 格测试为实验；未来战斗160格和80活跃单位是预算，不是实测承诺。|坚持真实最坏场景验收，报告帧时间P95/P99；先测100格农务+天气+合岛，再进入战斗开发。|目标最低配置连续运行，记录帧时间和内存；不能隐藏有碰撞物体来达标。|scale_rules.gd#const COMBAT_SCENE_TILE_BUDGET;FUTURE_FEATURES.md#场景与单位预算|优先'''
for line in DATA.splitlines():
    group, name, current, proposal, acceptance, ref, priority = line.split('|')
    add(group, name, current, proposal, acceptance, ref, priority)

rules = (ROOT/'game/scripts/development_rules.gd').read_text(encoding='utf-8-sig')
def dictionary(name):
    # These source constants are JSON-compatible dictionaries with trailing commas.
    start = rules.index('{', rules.index('const '+name+' '))
    depth = 0
    for i in range(start, len(rules)):
        depth += (rules[i] == '{') - (rules[i] == '}')
        if depth == 0:
            return json.loads(re.sub(r',\s*}', '}', rules[start:i+1]))
    raise ValueError(name)
names = dictionary('RESOURCE_NAMES')
def money(cost): return ' + '.join(f'{v} {names[k]}' for k,v in cost.items())
tech = dictionary('TECH')
tech_notes = {
'engine':'先保持推力与数量成长，显示造引擎和研究动力的收益差异。',
'efficiency':'显示当前机械节省量，避免让玩家误以为影响所有能源转移。',
'storage':'显示升级后容量；对照飞船500 E需求说明充电循环。',
'bioenergy':'把两种作物每份收益并排显示，研究后立即更新能源界面。',
'automatic':'在解锁时引导玩家建工厂并手选燃料，不自动代选。',
'mineral_energy':'注明燃烧矿物会减少建设库存；只烧玩家选中的来源。',
'geothermal':'明确岩浆晶120 E以及获取所需开拓等级。',
'hook':'展示射程的像素距离及实际覆盖圈，区分32逻辑格与80×64地块。',
'docking':'明确I可接大型和商店、II可接超级，先判断容量再消耗牵引资源。',
'development':'逐级列出采集门槛和III双倍收益；不要误写为提高100格容量。',
'radar':'展示720→1700→3000→5000可视范围；探索飞船仍另限2000。',
'terraform':'强调不可剪核心和断岛；不额外要求容量节点科技。',
'agri_automation':'分开科技等级和小屋建筑等级，显示半径升级需再升级建筑。',
'forestry':'显示3木+1水稻与180秒成长；不承诺立即提供满额防护。',
'shelter':'显示实际防护受树龄和健康影响，不简单相加多棵树。',
'forecast':'准确表述数值防护作用；地图本来可见天气，不误写成研究后才出现。',
'reinforcement':'列出每级解锁的3次加固及累计成本，先验证后期曲线。',
'recycling':'展示实际加固投入返还，不按当前重算价格虚增退款。',
'harbor':'纳入港口飞船整体回本测算，区分研究费与建造费。',
'exploration':'显示全部前置费用和首航所需能源，不只列研究价格。',
'layout':'解锁费与每次应用费分开显示，取消和存预设免费。'}
assert set(tech_notes) == set(tech), 'Every technology needs an individual proposal'
for key, item in tech.items():
    needs = '、'.join(tech[k]['name']+' '+str(v)+'级' for k,v in item['needs'].items()) or '无'
    add('科技逐项核对', item['name'], item['effect'], tech_notes[key],
        '检查未解锁、可升级、满级、缺材料四种状态；报价=实际扣费；旧存档等级不变。',
        'development_rules.gd#"'+key+'": {"name"', values=f'最高{item["max"]}级；首级 {money(item["cost"])}；后续每级×3。前置：{needs}。')
build_notes = {
'harbor':'保持外围和唯一限制；先确认专用美术与锚点，再替换占位图。',
'power':'展示推力、能耗、受损影响和科技建筑数量上限。',
'water':'显示单座等级增加的容量及全岛科技倍率，避免混淆。',
'grapple':'保持唯一；显示射程、等级和工作中不能搬迁的原因。',
'energy':'默认不选燃料；提示满能、缺料、未选来源与科技条件。',
'farm_hut':'新增前预览管理范围、覆盖农田数和与其他小屋的重叠区。',
'farm':'明确粮食费用实际扣水稻；开垦后仍须另有种子才能播种。',
'tree':'保持连续种植操作；每格分别校验空闲、资源和科技，失败不扣费。'}
costs = dictionary('BUILD_COSTS')
assert set(build_notes) == set(costs)
facilities = dictionary('FACILITY_NAMES') | {'farm':'开垦农田','tree':'林木扦插'}
for key, cost in costs.items():
    add('建造逐项核对', facilities[key], '以完好且符合类别条件的空闲地块为目标，执行前检查科技与材料。', build_notes[key],
        '显示费用、失败不扣费、成功恰好扣一次；重复点击不会叠建或复制。',
        'development_rules.gd#const BUILD_COSTS;island_development.gd#func build', values=money(cost))
for key, yields in dictionary('YIELDS').items():
    add('采集逐项核对', dictionary('TERRAIN_NAMES')[key]+'采集', '开拓III双倍收益；草/沙/成熟树无采矿科技要求，矿石/金矿需开拓I，岩浆需开拓II。采集后成为已采尽草地。',
        '保留一次性地形产出，在操作前显示本次收益及会失去的树木防护；资源枯竭后引导建设或探索。',
        '同一地块不能重复领取；设施占用或树木未成熟时拒绝；读档不重置采尽状态。',
        'development_rules.gd#const YIELDS;island_development.gd#func gather', values='基础产出：'+money(yields))
for name, mult, detail in [('晴天',1.55,'晴天增益区不同于无天气区×1'),('阴天',.75,'可能出现子天气'),('雨天',2.3,'促进作物生长'),('雷暴',.35,'闪电视觉与林木损伤须分别说明'),('雪天',.5,'可叠加积雪影响'),('飓风',.15,'扣农田耐久和进度，强风影响现有动画')]:
    add('天气逐项核对',name, detail, '保持当前基础倍率作为第一轮对照；对比有/无林木与预报的净收益及损失，再决定是否调数值。',
        '天气主倍率与详情一致；与夜间/健康/防护叠乘正确；不误把基础倍率当最终倍率。',
        'weather_system.gd#const GROWTH;main.gd#func _update_weather_hazards', values=f'基础生长×{mult:g}')
add('未来机制（未实现）','军队培养与战斗','需求记录已有军队、敌岛、头领和战利品，但当前没有完整战斗系统。',
    '先做独立战斗设计：胜败条件、操作方式、损失与撤退，再做单战区原型；不要把军队费用混入当前农务平衡。',
    '设计先评审；原型在独立测试入口运行，现有存档和自由建设可继续。','FUTURE_FEATURES.md#玩家可以培养军队', '以后再说','未实现')
add('未来机制（未实现）','巨型敌岛与单位预算','总地形160格、常规单位约30–50、峰值80、头领最多3、名册500均为设计预算。',
    '按战区加载，先在最低配置测农务、天气、寻路、投射物同时运行；表现达标再开放更多单位。',
    '玩家100格时战区不超60格；不能仅隐藏仍会碰撞或攻击的对象。','FUTURE_FEATURES.md#场景与单位预算', '以后再说','设计预留')

def esc(value): return html.escape(str(value), quote=True)
def row_html(r):
    v = reviews[r['id']]
    refs = ''.join(f'<a href="https://github.com/mizuki0796-sys/flying_garden/blob/codex/project-update-2026-10-29/{esc(s["path"])}#L{s["line"]}" target="_blank" rel="noopener">{esc(s["path"])}:{s["line"]} · {esc(s["symbol"])}</a>' for s in r['sources'])
    return f'''<tr id="rule-{r['id']}" data-id="{r['id']}"><th scope="row"><span class="rule-id">{r['id']}</span><span class="group">{esc(r['group'])}</span><span class="name">{esc(r['name'])}</span><span class="badge">{r['status']}</span></th>
<td><p>{esc(r['rule'])}</p><p class="numbers">{esc(r['values'])}</p><p class="limit">{r['limit']}</p><details class="sources"><summary>代码依据</summary>{refs}</details></td>
<td class="editor"><label for="request-{r['id']}">修改提议（待评审，可编辑）</label><textarea id="request-{r['id']}" data-field="request" rows="5">{esc(v['request'])}</textarea><div class="row-options"><select data-field="decision" aria-label="处理方式"><option>未决定</option><option>修改</option><option>保留</option><option>删除</option></select><select data-field="priority" aria-label="优先级"><option>普通</option><option>优先</option><option>以后再说</option></select></div><details class="acceptance"><summary>验收要求 / 补充说明</summary><label class="sr-only" for="acceptance-{r['id']}">验收要求</label><textarea id="acceptance-{r['id']}" data-field="acceptance">{esc(v['acceptance'])}</textarea></details><div class="print-review"></div></td></tr>'''

assert len({r['id'] for r in rows}) == len(rows)
assert all(reviews[r['id']]['request'] and reviews[r['id']]['acceptance'] for r in rows)
hashes = {s['path']:hashlib.sha256((ROOT/s['path']).read_bytes()).hexdigest() for r in rows for s in r['sources']}
catalog = dict(schema=1, auditDate=DATE, rows=rows, sourceHashes=hashes)
general = '推荐顺序：①暂停与失败不扣费、存档和活动任务恢复；②前期资源/能源闭环及轻伤修缮成本；③抓钩、合岛、布局与Y排序的边界验证；④港口飞船回本测算及独立美术方案；⑤最后再设计战斗。所有数值调整都先实测，再批准执行。本文件不代表已实施这些建议。'
packet = dict(schema=1, auditDate=DATE, documentId='proposal-2026-10-30-v1', reviews=reviews, general=general)
template = (ROOT/'.codex_tmp/mechanics-review-template.html').read_text(encoding='utf-8-sig')
template = re.sub(r'<script type="application/json" id="embeddedDraft">.*?</script>', '<script type="application/json" id="embeddedDraft">__DRAFT__</script>', template)
template = template.replace('现有机制修改表','全游戏机制修改提议').replace('我的修改方案','修改提议 / 你的决定').replace('2026_10_26','2026_10_30')
template = template.replace('现有机制 · 修改工作表', '全游戏机制 · 修改提议').replace('16 项科技 · 全部分级费用', f'{len(tech)} 项科技 · 现行费用与前置')
result = (template.replace('__AUDIT_DATE__',DATE).replace('__ROWS__','\n'.join(map(row_html, rows)))
          .replace('__DATA__',json.dumps(catalog,ensure_ascii=False).replace('<','\\u003c'))
          .replace('__DRAFT__',json.dumps(packet,ensure_ascii=False).replace('<','\\u003c'))
          .replace('__ROW_COUNT__',str(len(rows))).replace('__GROUP_COUNT__',str(len(groups))))
intro = f'<section class="extra"><h2>评审范围与建议顺序</h2><p>本地工作区快照：{DATE}。覆盖 {len(groups)} 类、{len(rows)} 项，含全部 {len(tech)} 项科技、{len(costs)} 项建造、6 类采集与6类天气。每条有当前规则、修改提议、验收要求及代码依据。所有“处理方式”默认未决定；预填建议不等于批准。</p><p>{general}</p><p>来源链接指向当前工作分支；上传前或分支继续变化时，行号可能不同，请以同时记录的函数名定位。此表不上传仓库，不自动改变游戏。</p></section>'
result = result.replace('<nav id="navigation"', intro+'<nav id="navigation"')
result = result.replace('本次核对与表格验证不代表游戏完整回归测试。','本次为代码与文档核对；建议中的收益、成本与性能目标尚未经过完整平衡实测。')
assert not re.search(r'__[A-Z_]+__', result), 'Unexpanded template marker'
output = OUT/'全游戏机制修改提议-2026-10-30.html'
output.write_text(result,encoding='utf-8')
(OUT/'mechanics-proposals-source.json').write_text(json.dumps(catalog,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(dict(output=str(output), rows=len(rows), groups=len(groups), sources=len(hashes)),ensure_ascii=False))
