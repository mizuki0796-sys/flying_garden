# flying_garden 设施概念组 v1

状态：**已入库；风格候选概念稿，不直接作为运行时贴图**  
生成日期：2026-10-23  
视觉基准：[`../../01_islands_sky/flying_garden_tile_style_reference/`](../../01_islands_sky/flying_garden_tile_style_reference/)

本组把现有三类设施单独重做为透明 PNG。建筑与底座使用同一套 2D 马赛克像素语言，优先通过大轮廓和功能部件辨认用途。

| 玩法类型 | 文件 | 设计重点 |
|---|---|---|
| `power` | `engine_room_concept_v1.png` | 引擎室 / 动力机房；铜色飞轮、烟囱和暖色屋顶 |
| `water` | `energy_storage_room_concept_v1.png` | 储能室；水罐、能量电池和蓝绿色穹顶 |
| `grapple` | `grapple_workshop_concept_v1.png` | 抓钩小屋 / 工坊；卷扬机、吊臂和大抓钩 |

## 使用规则

- 三张图均为 1536×1024 RGBA 概念稿，不直接作为碰撞、寻路或运行时精灵。
- 转为正式像素资产时，设施底座必须匹配约 80×64 地块逻辑网格，主体可以向上超出，但不可遮蔽相邻格的操作反馈。
- 保留“屋顶主色 + 深绿墙体 + 单一功能部件强调色”的识别逻辑；不要增加写实金属、高光渐变或复杂纹理。
- 外沿若有半透明光晕，正式切片必须清除。运行时版本通过验收前，不复制到 `game/assets/`。

## 来源

本组由 OpenAI ImageGen 以项目已确认的地块基准为风格参考生成，属于项目内部原创概念素材；不是第三方素材包。
