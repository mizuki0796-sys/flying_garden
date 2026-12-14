# flying_garden 地形概念组 v1

状态：**已入库；风格候选概念稿，不直接作为运行时贴图**  
生成日期：2026-10-23  
视觉基准：[`../flying_garden_tile_style_reference/`](../flying_garden_tile_style_reference/)

本组把当前玩法中的七类地形分别做成独立透明 PNG，用于确认材质语言、色板和地图辨识度。全部遵循已确认的纯 2D 正交、粗颗粒马赛克像素、浅土石侧切面方向。

| 玩法类型 | 文件 | 设计重点 |
|---|---|---|
| `grass` | `grass_tile_concept_v1.png` | 中心留白，少量草簇和碎石 |
| `farm` | `farm_tile_concept_v1.png` | 草皮包边，四道深棕耕地垄沟 |
| `sand` | `sand_tile_concept_v1.png` | 浅赭沙面、稀疏枯草和石块 |
| `tree` | `tree_tile_concept_v2_large.png` | **当前优先版本**；大树约为小人 2.75 倍高，树冠接近单格可用宽度 |
| `rock` | `rock_tile_concept_v1.png` | 灰岩表面、低矮岩块与裂纹 |
| `lava` | `lava_tile_concept_v1.png` | 深色玄武岩、纯色岩浆池与裂隙 |
| `gold` | `gold_tile_concept_v1.png` | 灰褐矿面、三组黄赭金矿脉 |

## 使用规则

- 这些文件是高清方向稿，尺寸在 1402×1122 至 1536×1024 之间，不可直接任意缩小后接入游戏。
- 制作运行时地块时，按约 80×64 逻辑网格重新描像素，并保持所有类型的外轮廓、顶面高度和侧切面高度一致。
- 外沿若有半透明暗边或彩色预览晕色，属于 ImageGen 方向稿残留，正式切片必须清除。
- 运行时版本完成验收前，不复制到 `game/assets/`，不替换当前地形资源。

`tree_tile_concept_v1.png` 保留为历史小树方案；后续树木比例以 `tree_tile_concept_v2_large.png` 和 [`../../02_farming_crops/flying_garden_pixel_crops_v1/tree_farmer_crops_scale_reference_v1.png`](../../02_farming_crops/flying_garden_pixel_crops_v1/tree_farmer_crops_scale_reference_v1.png) 为准。

## 来源

本组由 OpenAI ImageGen 以项目已确认的地块基准为风格参考生成，属于项目内部原创概念素材；不是第三方素材包。
