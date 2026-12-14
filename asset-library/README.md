# flying_garden 2D 素材库

这里集中存放为 `flying_garden` 筛选的 2D、Q 版/可爱风、种植与空岛题材素材。素材库与 [`../game/`](../game/) 分离，未经选型的素材不会直接进入 Godot 工程。

当前已整理 **25 个可追溯第三方素材包**，并新增 **1 套项目原创地块视觉基准**与 **3 套原创衍生概念组**。第三方库含 8,975 个 PNG/SVG/JPG 等视觉文件；含原始压缩包与说明共 9,224 个文件，约 63.5 MB。全部第三方 PNG（含原始文件副本）已通过文件头完整性检查，31 个 ZIP 均已成功解压。

## 推荐先看

1. [`REFINED_SHORTLIST.md`](REFINED_SHORTLIST.md)：精致像素成品素材的优先选型。
2. [`STYLE_GUIDE.md`](../docs/guides/STYLE_GUIDE.md)：当前正式画风，以及如何从大量素材中维持统一。
3. [`01_islands_sky/flying_garden_tile_style_reference/`](01_islands_sky/flying_garden_tile_style_reference/)：已确认的地块视觉基准原图与制作规范。
4. [`01_islands_sky/flying_garden_pixel_terrains_v1/`](01_islands_sky/flying_garden_pixel_terrains_v1/)：草地、农田、沙地、林木、岩石、岩浆、金矿七类概念稿。
5. [`02_farming_crops/flying_garden_pixel_crops_v1/`](02_farming_crops/flying_garden_pixel_crops_v1/)：水稻、番茄五阶段概念稿与树—人—作物比例基准。
6. [`04_buildings_props/flying_garden_pixel_facilities_v1/`](04_buildings_props/flying_garden_pixel_facilities_v1/)：引擎、储能、抓钩三类设施概念稿。
7. [`CATALOG.md`](CATALOG.md)：完整候选清单、适用位置和采用建议。
8. [`LICENSE_INDEX.md`](LICENSE_INDEX.md)：已经下载素材的来源和授权要求。

## 目录结构

| 目录 | 用途 |
|---|---|
| `01_islands_sky/` | 浮空岛块、草地、岩石、雪地、天空地貌 |
| `02_farming_crops/` | 农田、作物生长阶段、种子、蔬菜、季节地块 |
| `03_characters_animals/` | 玩家基础、鸡、猪、狗、鼠及 Q 版动物 |
| `04_buildings_props/` | 房屋、家具、树木、花盆、城镇物件 |
| `05_ui_icons/` | 面板、按钮、输入提示、食物/农具/库存图标 |
| `06_weather_vfx/` | 云层、背景和后续天气特效 |

每个已下载素材包中：

- `original/` 保存原始下载文件或压缩包；
- `files/` 保存可直接浏览和筛选的解压文件；
- 来源与许可统一记录在 [`LICENSE_INDEX.md`](LICENSE_INDEX.md)，不要删除。

## 当前 CC0 原型组合

- 主地图地形：`oga_field_of_floating_islands_cc0`，必要时混用 `oga_floating_islands_cc0`。
- 种植系统：`oga_farming_crops_16x16_cc0`（生长阶段）+ `oga_free_farm_assets_2d_cc0`（工具、土地和 GUI）。
- Q 版农场补充：`kenney_pixel_platformer_farm_cc0`、`oga_chicken_and_pen_cc0`。
- 角色与动物：`kenney_animal_pack_cc0` + `oga_base_character_16x16_cc0`，最终需统一轮廓和调色。
- UI：优先从 `kenney_pixel_ui_cc0` 里挑结构，再按 Micro Macro Farm 的柔和浅色、圆角卡片感重绘配色。
- 物品图标：`oga_cc0_food_icons` 数量最大，先按 16×16 / 32×32 和统一描边筛一轮。

以上组合仅用于机制原型。正式画面以项目原创地块视觉基准为准；[`REFINED_SHORTLIST.md`](REFINED_SHORTLIST.md) 中的成套精品素材只作为补件和内容参考，不能直接改变已确认的投影、像素颗粒与色板规则。

## 重新下载

在 PowerShell 中进入本目录后运行：

```powershell
.\download-assets.ps1
```

已有原始文件会跳过；需要覆盖下载时运行 `.\download-assets.ps1 -Force`。

> 提醒：CC0 素材可直接改造。`Farming Tool Icons` 是 CC-BY 3.0，使用时必须署名 Calciumtrice。候选清单中的 itch.io 商业包或禁止再分发素材没有下载进仓库。
