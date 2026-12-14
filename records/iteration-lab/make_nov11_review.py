from pathlib import Path
import json,re,html
root=Path.cwd()
dest=root/'docs/guides/design'
page=next(dest.glob('*11-06.html')).read_text(encoding='utf-8')
rules=(root/'game/scripts/development_rules.gd').read_text(encoding='utf-8')
rows=[]
def table(k):
    s=rules.split('const '+k+' := ',1)[1]
    return json.JSONDecoder().raw_decode(re.sub(r',\s*}', '}', s))[0]
def add(group,name,rule,src):
    path='game/scripts/'+src+'.gd'
    assert (root/path).is_file(),path
    rows.append(dict(id=f'FG-{len(rows)+1:03}',group=group,name=name,status='已实现',rule=rule,values='',limit='',sources=[dict(path=path)]))
def section(group,data):
    for line in data.strip().splitlines():
        name,rule,source=line.split('|')
        add(group,name,rule,source)
section('01 开局与世界', '''
墙边出生|新局浮岛中心在北侧墙内沿往里 6 格（384 世界像素）。出生点仍作为航区、初始资源岛、天气和软边界的坐标原点。|ring_wall
初始浮岛|5×5 共 25 格，中央 3×3 为农田，初始储能室为核心。靠采集、种植和研究自行发展。|island_tiles
初始物资|第 1 天 08:00 开始，78 金、150 E、木 12、石 8、矿 6、岩浆晶 0，稻种 3、番茄种 2。|main
昼夜时钟|模拟运行时每秒推进 5 个游戏分钟，午夜换日；18:00 至次日 06:00 作物生长再乘 0.8。|main
航区生成|固定种子生成 640 px 航区。以浮岛为中心加载附近航区，修改过的外岛进入航区记录。|world_layout
初始林地岛|出生点东侧 450 px、北侧 100 px 有引导用普通林地岛；围墙过滤按墙圆心计算。|world_layout
外岛种类与规模|林地、矿石、沙地、草甸、火山、金矿六类。离开起始区后有机会生成大型和超级岛。|world_layout
岛屿容量|主岛正常上限 100 格。超限时整岛拒绝接入，剪裁或崩落释放容量。|scale_rules
''')
section('02 围墙与突破','''
材质和层厚|同心环内半径 10000 格，总厚 15 格。从内向外依次为原木 5、碎石 4、混凝土砌块 3、整体水泥 2、合金 1。|ring_wall
墙体几何|世界一格为 80×64 px。按格心半径判定材质，斜向保持阶梯；地图显示当前可见的实体墙格。|ring_wall
墙块耐久|五种材料每格分别为初级普通地块的 3、5、7、9、11 倍，即 300、500、700、900、1100 HP。|ring_wall
撞墙门槛|低速只阻挡。迎撞法向速度至少 35，冷却 2 秒，接触的浮岛地块按速度与加固程度扣耐久。|ring_wall
伤害与缺口|以浮岛质量、法向速度及实际支付的耐久分摊撞击伤害。墙格降到零后可通行，缺口与部分损伤分别保存。|ring_wall
投影与连接|内侧 15 格共用投影，外沿随格阶梯，靠墙最暗。木纹和错缝砖连续，合金锈斑按位置分散；缺口露出深灰底面。|ring_wall
传闻与突破记录|首次勘探不同岛可得传闻。最深突破达到 5、9、12 格时可在帮助中读记录；整座岛穿过外沿后记为已穿墙。|ring_wall
墙外世界|墙内生成野岛，穿墙后可返航。进入墙体及墙外时商人停止到访。飞船和野岛也受实体墙阻挡。|ring_wall
历史世界兼容|新局采用近墙出生；早期环墙存档沿用原圆心。直墙存档恢复原直墙，早期无墙存档保留无墙布局。|save_slots
''')
section('03 驾驶、地图与操作','''
动力与惯性|WASD 或方向键持续施加推力。动力室、科技和健康影响推力，岛质量与阻力决定加速和速度上限。松键后逐渐制动。|main
移动能耗|航行与施加推力分别消耗能源，费用受质量和效率影响。耗尽能源后仍可经营农田。|main
云海软边界|相对出生区超过软边界距离时速度上限降至 50%。该减速区和实体围墙独立判定。|main
急停|空格急停消耗 25 E，短暂失控，损失最多 8 格非空作物，按数量的 30% 向上取整。|main
障碍预警|根据相对速度及接近方向提示碰撞风险；实际撞击由占用地块和船体判定。|main
玩家镜头|滚轮拉近或恢复常规视野。镜头跟随浮岛，也可切换飞船跟随。|main
天空地图|M 打开并暂停模拟。WASD 平移，滚轮以鼠标为中心缩放，左键标记、右键清除。关闭后按方向标记手动驾驶。|navigation_view
雷达与观察|科技影响可探测范围。地图悬停约 0.55 秒显示详情；现实视角对准附近外岛按 E 展开信息。|navigation_view
HUD 与工具|顶栏显示日期、天气、资源、质量与能源。左侧图标进入工具与面板，右键地块执行可用操作。|main
面板暂停|天空地图、存档和相关模态界面会暂停模拟；交易界面内商人停留时间仍会减少。|main
''')
section('04 天气与灾害','''
前五天附近灾害率|游戏日 1 至 5，符合降水条件时雷暴、雪、飓风合计 0.5%，其余为雨。按天气格和周期的固定抽样计算；刷新和读档不会反复抽奖。|weather_system
附近范围与恢复|以移动中的玩家岛为中心，降水区边缘距离玩家不超过 1000 px 即受保护（中心距 ≤ 3200 px）。远处及第 6 天起沿用常规权重。|weather_system
天气区域|8000 px 天气格，读取周围 3×3 格。周期 240–320 秒、活动 170–220 秒，云层随时间缓慢漂移；降水位于父云层内。|weather_system
常规降水权重|进入降水阶段后，飓风 14%、雷暴 20%、雪 18%、雨 48%。这些是降水事件的权重，并非每日受灾概率。|weather_system
天气重叠与增益|重叠时优先级为飓风、雷暴、雪、雨、阴、晴。生长倍率依次为 0.15、0.35、0.50、2.30、0.75、1.55。|weather_system
积雪与飓风伤害|雪每 8 秒、飓风每 6 秒选取农田。飓风基础扣 28 耐久，活作物损失 0.35 生长进度，防护可减免。|main
树木与预报|树木按生长、生命、所在格耐久提供防护。天气预报与林木防护影响减灾；灾害也会损伤树木。|land_systems
天气画面|雨雪、雷电、风摆和飓风烟朵与天气联动；天气区域可在天空地图查看。|main
''')
section('05 抓钩、碰撞与扩岛','''
抓钩解锁和发射|研究并建造抓钩小屋，选抓钩后瞄准发射。发射点、距离和费用随设施与科技变化。|main
命中与负重回收|命中实际目标后拖回；目标越重回收越慢，执行期间持续耗能。可取消作业。|main
固定与合岛|拖到主岛附近后进入固定与接入阶段。按等级检查岛规模，并在命中、固定和提交时检查容量。|main
地块接入|寻找相邻空格，保留并入地块的属性及设施；接入后更新岛质量、轮廓及可操作范围。|island_tiles
野岛碰撞|按双方实际占用地块接触，速度与质量影响碰撞。高速撞击可引发连锁损伤，加固格先扣耐久。|island_physics
崩落与连通|地块销毁会失去建筑、作物。主岛保留和核心四向连通的部分；野岛保留最大连通块。核心毁坏触发游戏结束。|island_physics
''')
section('06 农业、林业与地块管理','''
种植与收获|水稻和番茄消耗对应种子，成熟后可手动或自动收获。基础成熟时间 45 秒，进度受天气、昼夜及地块健康影响。|main
增产与收益|作物增产科技提高收成和收获金币。基础收获金币水稻 2、番茄 4；返还种子按原规则结算。|development_rules
采集与耗尽|按地形结算资源，外岛或主岛的已采尽状态持续保留。高效采集提升数量。|island_development
自动农务|管理小屋每 6 秒处理范围内农田，等级半径 2/3/4 格。可选稻、番茄或暂停；损坏、缺种等条件会中断作业。|island_development
管理范围重叠|重叠覆盖只结算一次，重叠区补种水稻。已有作物收获后再按设置补种。|island_development
林木生长|扦插树木逐步成长，基础 180 秒。四阶段生命上限为 25、45、70、100；枯死后变为可用地块。|land_systems
林木防护|直线半径 2 格，天然林基础 15%，防护林科技提升至 30% / 45% / 60%。多棵覆盖取最强防护。|land_systems
地块加固|每级科技解锁 3 次加固，共 15 次；每次耐久上限 +20，最高 400。首级 2 金加 1 石，逐次翻倍。|land_systems
修缮|费用按地块类别和损伤计算。修好后可恢复农务、建筑效率和开发操作。|island_development
剪裁与回收|按连通性、核心和设施限制办理。剪裁或回收消耗 2 金加 1 木；回收科技按 25% / 45% / 65% 返还加固投入。|land_systems
农田整平|花 2 金将农田恢复为普通地块并清除作物。|island_development
建筑迁移与升级|设施升级受科技上限控制。搬迁检查目标地块和设施状态，外围港口另有泊位条件。|island_development
整岛布局|拖动或框选移动地块，可交换位置。固定核心、保持四向连通、港口位于外围；抓钩或飞船作业时受限。|island_layout
布局预设与费用|3 个预设随档保存。应用消耗 500金/60木/80石/20矿，另按每移动一格加 40金/4木/6石/2矿。|island_layout
''')
section('07 能源、商人与交易','''
储能与补能|能源上限由储能科技和设施决定。工厂每 12 秒消耗所选燃料 1 份；满能或缺料暂停，补货后继续。|island_development
燃料选择|可停机或选稻、番茄、矿物、岩浆晶。稻各级 8/15/25 E，番茄 20/35/55 E，矿物 36/60/90 E，岩浆晶 120 E。|development_rules
商人到访|初次等待 45 秒，到访停留 75 秒，再次等待 210 秒。商人离场后交易按钮失效。|main
购买物资|石/矿/岩浆晶单价 10/35/90 金；2 稻种 4 金、2 番茄种 8 金、8 木 20 金。旅行补给包 12 金。|merchant_market
出售库存|水稻单价 1 金、番茄 2 金；另可卖 3 份矿物换 35 金。交易检查金币或存货。|merchant_market
''')
section('08 港口与探索飞船','''
建船与泊位|港口须建在外围。研究后建造唯一探索船，造价 25000 金、1200 木、800 石、600 矿、100 岩浆晶。|development_rules
充能与派遣|电池 500 E，停靠时从主岛充能。自动派遣在雷达和 2000 px 范围内寻找可采矿岛。|exploration_ship
目标与对接|探索科技 I/II/III 对应普通/大型/超级岛。低速接触后对接采矿，高速碰撞会伤船；船体耐久 100。|exploration_ship
飞行与载荷|飞船速度为 150/(1+2×载重/容量)。容量从 240 到满级 10000，载重还会影响惯性。|exploration_ship
采矿与溢出|从实际矿格取货。采矿间隔为 3 秒除以高效采集倍率，单次耗能为 288/货舱容量。溢出时暂停，确认后丢弃超出部分。|exploration_ship
返航与卸货|可召回，低电量、满载或无矿触发返航。港口四侧选择可用空泊位，返港卸货并充能。|exploration_ship
耗尽与救援|耗尽电量在原地待援。可用抓钩拖船回完好港口，或付 5000 金加每 80 px（向上取整）100 金救回，保留货物。|exploration_ship
飞船观察|工具栏可以跟随飞船，雷达显示船位与状态；主岛可在船出航期间继续移动。|navigation_view
''')
names=table('RESOURCE_NAMES'); tech=table('TECH')
def price(values):return '、'.join(f'{n}{names[k]}' for k,n in values.items())
for k,v in tech.items():
    needs='、'.join(tech[i]['name']+str(n)+'级' for i,n in v['needs'].items()) or '可直接研究'
    add('09 科技树',v['name'],f"最高 {v['max']} 级。前置：{needs}。首级：{price(v['cost'])}。{v['effect']}。",'development_rules')
add('09 科技树','升级费用','一般科技每级资源报价乘 3；高效采集、作物增产使用独立十级费用表。两条生产倍率曲线均为 1/2/3/5/8/12/18/27/40/60/90。','development_rules')
fac=table('FACILITY_NAMES')
for k,c in table('BUILD_COSTS').items():
    add('10 建造费用',fac.get(k,{'farm':'开垦农田','tree':'扦插林木'}.get(k,k)),f"每次建造或开发消耗 {price(c)}。",'development_rules')
for k,v in table('YIELDS').items():
    add('11 采集产出',table('TERRAIN_NAMES')[k],'基础产出为 '+price(v)+'，再按实际科技结算。','development_rules')
section('12 存档与进度','''
五档存读|F5 或侧栏管理 5 个存档位。覆盖、读取和退出时有相应确认。|save_slots
进度范围|记录岛屿地块、设施、作物、科技、资源、布局预设、天气时间与随机状态、商人、飞船、墙格及缺口。|save_slots
恢复作业|依据存档恢复活动航区、飞船及抓钩目标引用；恢复目的地标记后由玩家手动驾驶。|save_slots
安全写入|校验类型、资源、位置和状态，临时文件写入成功后再替换存档；不兼容或损坏数据拒绝读取。|save_slots
''')
# Keep the established editor and export/import code. Generate the static HTML and JS catalog together.
first=re.search(r'<tbody id="rows">(<tr.*?</tr>)',page,re.S)[1]
body=[]
for r in rows:
    tr=first.replace('WALL-01',r['id']).replace('01 核心设定',r['group']).replace('世界结构',html.escape(r['name'])).replace('已明确',r['status'])
    source=html.escape(r['sources'][0]['path'])
    tr=re.sub(r'<td><p style="white-space:pre-wrap">.*?</p></td>',lambda m:'<td><p>'+html.escape(r['rule'])+'</p><small>'+source+'</small></td>',tr,count=1,flags=re.S)
    body.append(tr)
page=re.sub(r'(<tbody id="rows">).*?(</tbody>)',lambda m:m[1]+''.join(body)+m[2],page,count=1,flags=re.S)
date='2026-11-11'
catalog={'kind':'current-mechanics-review-v1','auditDate':date,'rows':rows}
def inline(id,obj):
    global page
    page=re.sub(r'(<script type="application/json" id="'+id+r'">).*?(</script>)',lambda m:m[1]+json.dumps(obj,ensure_ascii=False,separators=(',',':')).replace('<','\\u003c')+m[2],page,flags=re.S)
inline('catalog',catalog)
inline('embeddedDraft',dict(schema=1,auditDate=date,documentId='current-mechanics-'+date,reviews={},general=''))
page=page.replace('厚墙突破','全游戏机制').replace('WALL DESIGN REVIEW','GAME MECHANICS REVIEW').replace('2026-11-06',date).replace('flying_garden_wall_review_v1_','flying_garden_mechanics_review_v1_')
page=page.replace('全游戏机制机制修改表','当前游戏机制审阅表').replace('全游戏机制 · 机制修改表','当前游戏机制审阅表').replace('讨论快照','实现快照').replace('一道厚墙 · 岛屿撞击 · 阶段发现','新局墙边出生 · 前五天天气保护').replace('讨论结论 / 数值 / 待确认问题','当前玩法与数值')
page=re.sub(r'按当前讨论整理，包含.*?</p>',f'共 {len(set(r["group"] for r in rows))} 类、{len(rows)} 项。可按分类浏览或搜索，逐条填写修改意见、优先级和验收条件。</p>',page,count=1)
page=re.sub('<p class="hint">.*?</p>','<p class="hint">浏览器会保存草稿。需要把意见带到另一台设备时，请保存已填写 HTML。</p>',page,count=1)
page=re.sub('<p class="footnote">.*?</p>',f'<p class="footnote">据当前游戏脚本整理，数值快照日期 {date}。</p>',page,count=1)
page=re.sub(r'<option value="confirmed">.*?</option><option value="proposed">.*?</option><option value="open">.*?</option>','',page,count=1)
page=page.replace('共 36 条内容',f'共 {len(rows)} 条内容').replace("'依据：本次对话；状态区分用户要求、暂定方案与待决策问题。'", "'依据：'+r.sources.map(s=>s.path).join('、')")
file=dest/f'当前游戏机制审阅表-{date}.html'
file.write_text(page,encoding='utf-8')
assert len(body)==len(rows)==len(set(r['id'] for r in rows)) and page.count('<tr data-id=')==len(rows)
print(len(rows),'rows',len(set(r['group'] for r in rows)),'sections')
