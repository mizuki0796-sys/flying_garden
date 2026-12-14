# flying_garden 精品像素素材精筛

目标：为已确认的项目原创画风寻找可重绘的内容、动作和结构补件。初次核对日期：2026-10-21；视觉基准更新：2026-10-22。

## 结论

**正式基准已经确定为 [`flying_garden_tile_style_reference`](01_islands_sky/flying_garden_tile_style_reference/)：纯 2D 正交、粗颗粒马赛克像素、浅土石侧切面。**

Sprout Lands、Penzilla 等第三方包不再决定主画风，只作为角色动作、作物种类、岛屿结构和 UI 构图参考。任何正式采用的内容都必须先按项目基准统一投影、像素密度、色板和硬边处理。

如仍需采购第三方补件，原组合的最低成本约为：

- Sprout Lands Premium：3.99 美元；
- Sprout Lands UI Premium：3.99 美元；
- Penzilla Floating Islands：页面为自定价格，但商业项目必须付费；
- 合计为 7.98 美元加 Penzilla 的购买金额。

这些素材都禁止把原始文件或修改后的素材包再次公开分发。因此购买完成后应放入 `local-premium-assets/`，不提交到公共仓库，只将实际用于游戏的导出图放进最终发行包。

## 补件方案对比（不得直接替代正式基准）

| 优先级 | 方案 | 画面倾向 | 完整度 | 价格 | AI | 建议 |
|---|---|---|---|---:|---|---|
| S | [Sprout Lands](https://cupnooble.itch.io/sprout-lands-asset-pack) + [UI Pack](https://cupnooble.itch.io/sprout-lands-ui-pack) | 柔和粉彩、Q版、治愈 | 农田、动物、角色劳动动画、成套 UI | $7.98 | 无 | 内容与动作补件候选；采用前重绘 |
| S | [Cozy Farm](https://shubibubi.itch.io/cozy-farm) | 温暖、清晰、传统农场 | 动物、建筑、农作物、四季、UI，单包较完整 | $3.99 | 无 | 性价比最高的单包方案 |
| A | [Cute Fantasy RPG](https://kenmi-art.itch.io/cute-fantasy-rpg) | 明亮、幻想、冒险感较强 | 角色生成、劳动/战斗动画、11种动物、农田、建筑、室内 | $2.99 | 无 | 后续要加入探索战斗时最好 |
| A | [Little Dreamyland](https://starmixu.itch.io/little-dreamyland-asset-pack) | 非常 Q、童话绘本感 | 农场、角色、牲畜、UI、室内，仍在更新 | $3.99 | 无 | 画风可爱，但素材规模较小 |
| A | [Tiny Wonder Farm](https://butterymilk.itch.io/tiny-wonder-farm-asset-pack) | 鲜艳16-bit、角色辨识度高 | 主角劳动动画、服装、农场、鸡舍、四季 | $5.99 | 无 | 适合强调角色与换装 |
| A | [Pocket Islands 32×32](https://schwarnhild.itch.io/pocket-islands-tileset-32x32) | 更细腻的32×32自然环境 | 47块自动地形、水动画、土地、作物、水獭角色 | 免费 | 无 | **免费精品首选**；商业可用但禁止再分发 |
| B | [Minifantasy Farm](https://krishna-palacio.itch.io/minifantasy-farm) | 8×8超迷你、复古 | 作物、动物、建筑、动作图标 | $4.99 | 无 | 可爱但像素尺寸太小，不符合“更精致”首选 |
| B | [Farming: Crops](https://tolee-mi.itch.io/farming-crops) | 干净、系统化 | 200+作物、成长阶段、农具、图标和地块 | $2.50 | 无 | 适合作物数量补充，不应单独定主画风 |
| 备选 | [KILN HARVEST](https://bitkiln.itch.io/kiln-harvest) | 传统16×16农场 | 数量极大并含Godot示例 | $2.99 | **AI辅助图形** | 数量惊人，但不作为主美术推荐 |
| 排除 | Cozy Farm Deluxe | 一致的27色色板 | 四季、动画、建筑、UI | $3.99 | **AI辅助图形** | 不采用，避免后期美术来源和一致性争议 |

## 空岛专项

| 素材 | 内容 | 授权提醒 | 用法 |
|---|---|---|---|
| [Penzilla Island Platformer Tileset](https://penzilla.itch.io/floating-islands) | 16×16/32×32、3套配色、32地块、16树木植物、建筑和视差背景 | 非AI；商业项目必须付费 | 仅参考岛屿侧壁和悬空边缘结构，按正式基准重绘 |
| [Pocket Islands](https://schwarnhild.itch.io/pocket-islands-tileset-32x32) | 32×32自然地形、草/岩/沙、动画水、农田、作物 | 免费商用；禁止再分发 | 仅参考俯视岛面和内容组织，按正式基准重绘 |
| 现有 `oga_field_of_floating_islands_cc0` | 16×16基础空岛块 | CC0 | 只做形状原型，不作为最终美术 |

## 历史候选组合（仅作补件评估）

### 路线 1：粉彩 Q 版补件

- 场景、人物、动物、种植：Sprout Lands Premium；
- UI：Sprout Lands UI Premium；
- 空岛侧壁：Penzilla，按 Sprout Lands 色板重调；
- 云和光效：重新绘制少量专用素材，避免混入低完成度 CC0 云图；
- 预计素材购买成本：约 8–12 美元。

### 路线 2：精致 32×32 免费路线

- 岛面、自然地形、动画水：Pocket Islands；
- 玩家：其水獭角色先作原型，后续定制成园丁；
- 作物：Pocket Islands 自带4种，其余按同一32×32风格扩绘；
- 空岛侧壁：自行重绘或购买 Penzilla 后放大、调色；
- 优点是画面更细；缺点是动物、建筑和 UI 需要额外补齐。

### 路线 3：完整低成本农场

- 主包：Cozy Farm 完整版；
- 空岛：Penzilla；
- 玩家角色：单独购买同作者角色包，避免直接使用页面展示但未包含的角色；
- 优点是成熟、无AI、素材完整；缺点是风格比 Sprout Lands 更传统，空岛梦幻感较弱。

## 购买和导入流程

1. 先确定上述一条路线，不同时购买多个主包。
2. 由你在 itch.io 账户中完成购买和下载；我无法代替你付款或接受第三方许可。
3. 下载后把 ZIP 放进本机 `asset-library/local-premium-assets/inbox/`。
4. 我再负责解压、核对许可、统一命名、建立 Godot TileSet/SpriteFrames，并只把游戏真正使用的资源接入 `game/assets/`。

## 不再作为成品主美术的旧素材

现有 OpenGameArt/Kenney CC0 内容不会删除，但降级为：

- 程序占位图；
- 地图碰撞和机制测试；
- 构图与功能参考；
- 缺失素材的重绘底稿。

它们不应再与精品主包直接混合出现在正式画面中。
