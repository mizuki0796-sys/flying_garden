extends RefCounted

const Rules = preload("res://scripts/development_rules.gd")
const RingWall = preload("res://scripts/ring_wall.gd")
var chapter := ""
var turn := 0
var lane := 0
# Oldest completed chapter first, for revisits once the current topics are familiar.
var read: Array = []

func choose(game) -> String:
	if game.merchant_guiding and "soil" not in read: return "soil"
	if not game.merchant_guiding and "trade" not in read: return "trade"
	var tech: Dictionary = game.development.tech
	var candidates: Array = []
	var damaged := false
	var damaged_farm := false
	for tile in game.island_tiles:
		if Rules.tile_health(tile) < 1.0:
			damaged = true
			if tile.kind == "farm": damaged_farm = true
	if game.explorer.stranded(): candidates.append("ship")
	if damaged_farm or game._weather_kind() in ["cyclone", "storm", "snow"]: candidates.append("farming")
	if game.energy < game.energy_capacity * 0.25: candidates.append("energy")
	if damaged: candidates.append("layout")
	for id in candidates:
		if read.is_empty() or read.back() != id: return id
	var struck_wall: bool = game.wall is RingWall and not game.wall.hp_left.is_empty()
	if game.wall.enabled and (game.wall.rumors > 0 or game.wall.depth > 0 or game.wall.crossed or struck_wall):
		candidates.append("wall")
	if tech.harbor > 0 or game.explorer.built or (tech.docking >= 2 and tech.storage >= 3): candidates.append("ship")
	if game.plots.size() > 9 or tech.forestry > 0 or tech.agri_automation > 0: candidates.append("farming")
	if game.island_tiles.size() > 25 or tech.terraform > 0: candidates.append("layout")
	if tech.bioenergy > 0 or "power" in game.merchant_built: candidates.append("energy")
	if tech.hook > 0: candidates.append("grapple")
	if tech.engine > 0: candidates.append("engine")
	if game.harvested > 0 or game.plots.any(func(plot): return plot.state > 0): candidates.append("harvest")
	candidates.append_array(["harvest", "engine"])
	if tech.engine > 0: candidates.append("grapple")
	if game.merchant_guiding: candidates.append("energy")
	else: candidates.append("trade")
	for id in candidates:
		if id not in read: return id
	for id in read:
		if id in candidates: return id
	return candidates.front()

func opening(game) -> String:
	var key := "default"
	if chapter in ["soil", "harvest"]:
		key = "planted" if game.harvested > 0 or game.plots.any(func(plot): return plot.state > 0) else "empty"
		if chapter == "soil":
			var place := "这一带的墙" if game.wall is RingWall and game.wall.enabled else "从前跑船时遇上的一道墙"
			var thanks := "多谢你借我地方修飞船。我年轻时也开过荒，开田、盖屋的活儿，我来教你。"
			var memory := "我沿着%s找过门。飞了好些天，竟又瞧见了我出发时系的那条红布。" % place
			return "\n".join([thanks, memory, CHAPTERS.soil.opening[key]])
		if chapter == "harvest" and game.harvested > 0: key = "harvested"
	elif chapter == "ship" and game.explorer.stranded():
		key = "towing" if game.explorer.towed else "stranded"
	elif chapter == "wall":
		if game.wall.crossed: key = "crossed"
		elif game.wall.depth > 0: key = "breach"
		elif game.wall.rumors >= 2: key = "rumors"
		elif game.wall.rumors == 1: key = "rumor"
		else: return "听这动静，你跟北边那堵墙打过照面了？先坐稳，看看岛边磕着没有。"
	return CHAPTERS[chapter].opening[key]

func answer(choice: int) -> String:
	var words: String = CHAPTERS[chapter].turns[turn][choice][1]
	lane = choice
	turn += 1
	if finished():
		read.erase(chapter)
		read.append(chapter)
	return words

func finished() -> bool:
	return not chapter.is_empty() and turn == CHAPTERS[chapter].turns.size()

func begin(game) -> void:
	if finished():
		turn = 0
		lane = 0
		if game.merchant_guiding: chapter = ""
	if chapter.is_empty(): chapter = choose(game)

func clear_turn() -> void:
	chapter = ""
	turn = 0
	lane = 0

func snapshot() -> Dictionary:
	return {"chapter": chapter, "turn": turn, "lane": lane, "read": read.duplicate()}

static func valid(data: Variant) -> bool:
	if not data is Dictionary or not data.get("read") is Array: return false
	if not data.get("chapter") is String or not data.get("turn") is int or not data.get("lane") is int: return false
	if data.lane < 0 or data.lane >= 3 or data.turn < 0 or data.turn > 3: return false
	if data.chapter == "":
		if data.turn != 0 or data.lane != 0: return false
	elif not CHAPTERS.has(data.chapter): return false
	if data.turn == 3 and data.chapter not in data.read: return false
	if data.read.size() > CHAPTERS.size(): return false
	for id in data.read:
		if not CHAPTERS.has(id) or data.read.count(id) != 1: return false
	return true

func restore(data: Dictionary) -> void:
	chapter = data.get("chapter", "")
	turn = data.get("turn", 0)
	lane = data.get("lane", 0)
	read = data.get("read", []).duplicate()

# Authored questions and replies, in the column order of the dialogue manuscript.
const CHAPTERS := {
	"soil": {
		"title": "把脚踩在土上",
		"opening": {
			"empty": "这九格好地，你打算把第一颗种在哪儿？",
			"planted": "你比我手快。种的是稻子，还是番茄？",
		},
		"turns": [
			[
				["我该点哪儿？", "挑种植工具，选好种子，再点田。就种你脚边那一格，过会儿好认。"],
				["要我帮您修船吗？", "扳手我带着呢。你去岛边挑块草地，用采集工具找找，稻种和番茄种都有。等我把手擦干净，咱们就下种。"],
				["您怎么认出那条布的？", "我从旧帆上剪的，缺角上还有我孙女缝的三针。一针长，两针短，错不了。"],
			],
			[
				["稻子和番茄，先种谁？", "想添田就留些稻子当粮。想攒金币，番茄一格收下来给得多些。"],
				["那棵树也能收？", "熟树能取木材，也掉种子。贴田的那棵你再瞧一眼，它站在那儿也能护田。"],
				["换个方向找过吗？", "找过。我把两趟画的航线摊在一块儿，嘿，两头的墨线接上了。"],
			],
			[
				["怎么知道能收了？", "用种植工具点一点。还嫩就能看进度，熟了就能收进仓。"],
				["草采完了，这格还要吗？", "留着呀。草里的东西采尽了，脚下这块地还能开田、盖屋。"],
				["您猜墙外有什么？", "这我可说不准。等你这岛能走了，也画一张自己的航图吧。到时候，我还想借来看一眼。"],
			],
		],
	},
	"harvest": {
		"title": "第一茬收成",
		"opening": {
			"empty": "那几格好土还空着。要不要一起挑颗种？",
			"planted": "我轻点儿走，别把你的苗踩了。",
			"harvested": "方才说看田，现在我想听听，你头一茬收了什么？",
		},
		"turns": [
			[
				["收一格能得什么？", "平常一格是一份作物。稻子另给两金，番茄四金，还你一颗同样的种。"],
				["缺木头去哪找？", "岛边的熟树。平常一棵六份木，正够盖一间引擎室用的木料。"],
				["十个金币能做什么？", "够研究一级作物增产，或一级高效采集。你今天打算多下田，还是多拿镐？"],
			],
			[
				["那我留几颗种再种？", "每收一格就够原地再播一回。要多种一格，再去草地或熟树那儿找种。"],
				["挖沙也有用？", "有。没升过采集的时候，一格有三份石材、六个金币。缺几块零钱，我就爱去沙地。"],
				["我挑增产，哪儿多了？", "你收下来的作物和金币都多；还给你的种，还是一颗。"],
			],
			[
				["苗怎么有时长得快？", "留意天色。雨水来了长得快，天黑了慢些。你等苗的工夫，正好出去采一格。"],
				["镐头为什么挖不动矿？", "研究岛屿开拓一级，再去试矿石和金矿。手里的起始矿物，今天就能拿来研究或造东西。"],
				["我想先开岛呢？", "那先给引擎留六十五金、九木、两份矿。这包含研究和盖房两笔钱，你起步时就凑得齐。"],
			],
		],
	},
	"trade": {
		"title": "老客带货归来",
		"opening": {
			"default": "前一趟我在你这儿看屋子一间间搭起来。这一趟轮到你当东家了。想要多少，自己往账上填。",
		},
		"turns": [
			[
				["稻子怎么收？", "一份一金。收割时进你口袋的那笔钱，当然也归你。"],
				["种子怎么包？", "稻种两颗四金，番茄种两颗八金。只缺哪样就挑哪样。"],
				["留着稻子还有用？", "开一格新田得十金，还要一份粮。把稻子留一份，锄头下去就不用再等。"],
			],
			[
				["番茄也是一金？", "番茄两金一份。我孙女喜欢熟透的，回程我得把篮子放平。"],
				["我缺盖房的木头。", "八份二十金，你缺几份就填几份。凑不成整金的，买货往上取整，卖货往下取整。总价写在旁边。"],
				["番茄留着能干吗？", "给你那间能源工厂添料呀。要留多少，看你打算走多远。"],
			],
			[
				["矿也能卖？", "三份矿物三十五金。先看看你要造的东西还缺几份，再翻账本。"],
				["缺一份矿也得等着采？", "我这儿能单买。石材十金，矿物三十五金，岩浆晶九十金一份。"],
				["今天只问价成吗？", "成。我记性不好，价钱可记得牢。你看看我的账，再看看自己的仓。"],
			],
		],
	},
	"engine": {
		"title": "第一次开动家园",
		"opening": {
			"default": "开这种船有件稀奇事。你坐着走，连你昨天种的那棵苗也跟着走。",
		},
		"turns": [
			[
				["有储能室就能开了吗？", "储能室里有电，还差出力的引擎。先研究动力工程一级，再挑一格空草地或沙地盖引擎室。"],
				["怎么试第一步？", "引擎装好，轻按一下方向键，松开。盯着旁边的岛看，两座岛的位置会慢慢错开。"],
				["怎么知道附近有什么？", "打开天空地图。先找那座在出生地东边、略偏北的林地岛，认得它就容易辨方向。"],
			],
			[
				["研究和盖房各要多少？", "图纸二十五金、三木、一矿。盖屋再花四十金、六木、一矿。我年轻时只带够了头一笔。"],
				["松手怎么还往前？", "你脚下是一整座岛。快靠近东西时早点松，别等树枝扫到帽子才想起减速。"],
				["地图上点一下就会过去吗？", "那是给自己留个方向。关掉地图，照着标记自己开。"],
			],
			[
				["以后岛重了呢？", "再研究动力工程，能多装引擎，推力也会长。受损的引擎室记得修。"],
				["真来不及停呢？", "空格急停。它费电，还会折损田里没收的作物；躲得开就早点收力。"],
				["还想看远一点呢？", "岛屿开拓一级以后，去研究天空雷达。看见远岛，再决定值不值得花电过去。"],
			],
		],
	},
	"energy": {
		"title": "给引擎留一顿饭",
		"opening": {
			"default": "你看它像晚饭。我认识一台机器，看它像回家的路费。",
		},
		"turns": [
			[
				["电少了该造什么？", "研究作物能源一级，再研究能源自动化，就能盖能源工厂。"],
				["田里哪样能补电？", "工厂认稻子也认番茄。同一级作物能源，一份番茄换的电更多。"],
				["多盖储能室有用吗？", "有，能多装些电。要往里添电，还得让工厂有料可吃。"],
			],
			[
				["厂盖好了怎么开工？", "去能源面板，选你舍得花的一样。工厂只吃你点的那样。"],
				["能喂它矿物吗？", "能源自动化之后，再学矿物能源。原来留着造屋的矿，也能拿来赶路。"],
				["走同样的路能少用电吗？", "动力工程一级之后有能耗优化。常年开船的人，省下来的电比看上去多。"],
			],
			[
				["它怎么自己停了？", "瞧两样，电是不是满了，你选的那样是不是用光了。缺料就补，想留粮就停机。"],
				["岩浆晶值多少电？", "学会地热转化，一份一百二十。得先有能源自动化和岛屿开拓二级。"],
				["要是眼下已经没电？", "田还可以照种照收，岛上的料也能采。先在家把工厂和燃料备好，再惦记远路。"],
			],
		],
	},
	"grapple": {
		"title": "把隔壁那座岛牵回来",
		"opening": {
			"default": "上回隔着云看那片林子，今天要是绳够长，它就能长在你家旁边。",
		},
		"turns": [
			[
				["绳从哪里放？", "动力工程一级往下学抓钩工程，再盖一座抓钩小屋。选抓钩，瞄准附近的小岛发射。"],
				["怎么知道岛上有啥？", "雷达范围内，对准外岛地块按 E 看。想算它值多少，再靠近一点勘探。"],
				["拖回来能留下什么？", "等固定好，土、树、矿会连着地块拼到你岛边。你得给整座岛留地方。"],
			],
			[
				["怎么拖得这样慢？", "沉东西收绳慢，绞盘还一直用电。第一回挑座小的，盯着能源条。"],
				["勘探费带多少？", "初次通常八金一份粮。开拓三级把金币那份减到四金。我还在旧地图背面抄过些墙的传闻。"],
				["拉到身边就完事了？", "再等固定做完。绳子把岛拉近，固定完的地块才归你用。"],
			],
			[
				["想让绳子够远点呢？", "升抓钩工程，射程会长，绞盘也更省电。往远处发钩前，先看看手头的电。"],
				["那座大岛能带走吗？", "抓钩工程二级以后再学岛屿对接。对接一级可接大型岛，二级才轮到超级岛。"],
				["再来一座会不会装不下？", "通常上限一百格，得把来岛整座算进去。位置不够，它就接不上。"],
			],
		],
	},
	"farming": {
		"title": "有人替你照看这片田",
		"opening": {
			"default": "我坐这儿歇会儿。你最想省下的，是播种的工夫，还是风过了补田的工夫？",
		},
		"turns": [
			[
				["谁能帮我收？", "研究小屋升级，盖自动化管理小屋。给它选种什么，近处的田就有人管播种和收获。"],
				["哪棵树值得留？", "看看离田两格以内的树。健康的熟树护田最好。要自己种，先研究空岛林业。"],
				["怎么头几天少见坏天气？", "开头五天，你附近的雪、雷暴和飓风很少。第六天起，出门前要多看一眼天。"],
			],
			[
				["它怎么漏了一格？", "先瞧那格在不在范围里，再看小屋开没开、田和屋伤没伤、那样种子还有没有。"],
				["能自己种出一排吗？", "找空草地，拿三木和一份粮扦插一棵。小苗得慢慢长，别刚插下去就拔来当木料。"],
				["快遇上飓风了呢？", "先收掉已经熟的。飓风会伤田，还会打掉没收作物的生长进度。"],
			],
			[
				["明明选番茄，怎么种出稻子？", "瞧，是不是两间开着的小屋都管到这格？它们重叠的地方会补稻种。"],
				["挤几棵在一起更挡风吗？", "一格田只取护得最好的那棵。想护更多田，就把树错开；想护得更牢，学防护林工程。"],
				["灾后从哪儿下手？", "右键受损的田，先修好再播。空岛林业之后能研究天气预报，下回天气对收成的影响也会变。"],
			],
		],
	},
	"layout": {
		"title": "给家园挪个位置",
		"opening": {
			"default": "你这岛长得真快。我从前站这儿就能洗靴子，现在得多走好几步。",
		},
		"turns": [
			[
				["碰掉一角，先看哪儿？", "先认准那间核心储能室。和它断开了的地块会掉；核心毁了，这趟就到头了。"],
				["我能把一块地放掉吗？", "岛屿开拓一级之后学岛屿剪裁。先挑边上一格，看看拿走它，后面的地还连不连着家。"],
				["怎么把田挪到一起？", "岛屿剪裁加上开拓二级，就能研究整岛规划。打开布局，可以单拖一格，也能框选一片。"],
			],
			[
				["哪块值得加固？", "挑常挨撞的岛缘。开拓一级能学地块加固，每级给每格再开三次机会，每加一次就多二十耐久上限。"],
				["以前花的加固钱白费了？", "剪裁之后还能学地块回收，走回收这条路能取回一部分加固用料，等级越高拿回越多。"],
				["怎么留得住我摆的样子？", "有三个预设可记位置。哪怕只挪一格，应用布局也要付钱和材料，先看报价。"],
			],
			[
				["坏了一格要重新造？", "还在的格子先看修缮报价。修回来，田能再播，设施也能好好干活。"],
				["哪格最不能动？", "记好核心，四面相邻能一路走回核心才算连着。斜着搭一个角，靠不住。"],
				["怎么摆好了却不能应用？", "先收钩、等飞船靠好，再看核心、连通和港口。港口要留在外围，我也怕船回来没地方靠。"],
			],
		],
	},
	"ship": {
		"title": "等一艘船回家",
		"opening": {
			"default": "你开岛去找矿，我见识过。哪一天你能坐在家里，看见矿自己回来了？",
			"stranded": "飞船剩 %d 点电就能求救了。按 B 点「飞船」，就能看到紧急救援的报价。" % Rules.SHIP_RESCUE_CHARGE,
			"towing": "抓钩已经挂住你的飞船了。这趟收绳用的是主岛的电。",
		},
		"turns": [
			[
				["先把港口造在哪儿？", "岛屿对接二级、储能工程三级，才好研究空岛港口。港造在岛缘，给船留一侧空泊位。"],
				["船能替我跑哪趟？", "派它去附近的矿岛。等船在岛边减速贴稳，点船旁的对接按钮，它才开始采。之后你就能回去照看田。"],
				["出发前该看什么？", "看港口、看电。船靠港时从主岛充电，自动派遣得等电池充满五百。"],
			],
			[
				["有港了，还缺哪张图？", "探索飞船还要动力工程三级、天空雷达二级和港口科技。图纸齐，再备料造船，全岛共用这一艘。"],
				["大岛它也认吗？", "探索一级去普通岛，二级去大型，三级去超级岛。你替主岛学的对接本事，飞船得另学。"],
				["回来的时候怎么慢了？", "货舱沉了。看它靠近就给它让个空位，低速才能泊稳，回来卸货再充电。"],
			],
			[
				["先升货舱还是采得快？", "总是装满就回，研究飞船扩容；老是等它采，研究高效采集。前者还省单次采矿的电。"],
				["能半路叫它回来吗？", "能召回。它自己遇到低电、货满或采无可采也会返航。你急着用矿，就早些喊。"],
				["真没电，漂外头了呢？", "带抓钩去，把船拖回完好的港口。也能看报价付救援费，把船和货一道接回。"],
			],
		],
	},
	"wall": {
		"title": "北墙那头",
		"opening": {
			"rumors": "你也听过墙的两种说法了？坐，我说说我听过的。",
			"rumor": "你从哪座岛听说这面墙的？",
			"breach": "你看那道口子，我画在地图上，总算有个认路的记号了。",
			"crossed": "今天你说，我听。过了最后一层，回头还看得见咱们这头吗？",
		},
		"turns": [
			[
				["谁把岛圈起来的？", "我抄到的旧航记上，有人叫它庇护，也有人叫它牢笼。落款那一角偏偏破了。"],
				["得找哪一道门？", "这圈墙上，能撞开的地方都能留缺口。原木外面有碎石，再往外还有三层。"],
				["拿自己的岛碰，哪儿先疼？", "迎着墙的那一格先挨力，后面的也吃反冲。看看核心在哪边，再选朝哪一面靠。"],
			],
			[
				["能找到别的说法吗？", "靠近另一座岛做头一次勘探，可能还有传闻。听过的去帮助里翻，省得像我一样记岔。"],
				["挨着墙慢慢顶行吗？", "贴着只会被挡住。得退开，有了正对墙面的速度再撞，一趟一趟把墙格撞开。"],
				["怎样少折几块地？", "把常迎撞的地块加固，每趟回来查耐久、修好再去。墙上的旧伤还在，用不着一口气拼完。"],
			],
			[
				["墙里这些字，您读过吗？", "见过抄本。打到第五、第九、第十二格，帮助里会陆续有记录。最后一句，我留给你自己读。"],
				["开了个小眼就算过去了？", "得让整座家园都过外沿。想想你岛最宽的那一截，也得容得下。"],
				["我过去了，您还来看我吗？", "我的买卖走墙里这段路。哪天你带着田回来，我还把缆绳系在老地方。"],
			],
		],
	},
}
