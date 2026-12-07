# flying_garden 指导文档

制作规范、机制说明、设计任务单和审阅表统一存放在这里。新增指导文件按下面的分类归档；游戏脚本、素材和预览工具仍保留原路径。

## 常用入口

跨项目游戏制作技能可独立复用：[玩法规则与边界样例](skills/game-rule-examples/SKILL.md)、[玩家操作反馈诊断](skills/game-action-feedback/SKILL.md)、[试玩问题复现](skills/game-playtest-repro/SKILL.md)。

| 内容 | 入口 |
| --- | --- |
| 当前游戏机制（可填写修改意见） | [2026-11-11 全游戏审阅表](design/当前游戏机制审阅表-2026-11-11.html) |
| 现有声音试听、天气与航行声音计划 | [游戏声音审阅表](design/游戏声音审阅表.html) |
| 玩家发展阶段、科技前置与分段聊天 | [风车帽爷爷到访剧本](design/风车帽爷爷到访剧本.md) |
| 写故事、整理爷爷的闲聊谈资 | [爷爷闲聊故事表](design/爷爷闲聊故事表.html) |
| 填写爷爷解释游戏机制时的台词和言行边界 | [爷爷机制言行约束表](design/爷爷机制言行约束表.html) |
| 五种墙块素材与连接接入（当前入口） | [素材、连接逻辑与归档说明](complex_ui/WALL_ART_INTEGRATION.md) |
| 单道厚墙、岛屿撞击、阶段线索与奖励 | [厚墙突破玩法整理](design/厚墙突破玩法整理-2026-11-06.html) |
| 已废止：登岛作战原型历史记录 | [原型说明](combat/LANDING_PROTOTYPE.md) |
| 已废止：登岛战斗历史方案 | [可填写的 HTML 审阅表](design/登岛作战设计审阅表-2026-11-04.html) |
| 建筑、设施、复杂 UI 与动画流程 | [复杂 UI 动画指南](COMPLEX_UI_ANIMATION_GUIDE.md) |
| 像素风格、比例与素材选用 | [统一画风指南](STYLE_GUIDE.md) |
| 新任务填写范围 | [制作任务单模板](complex_ui/BRIEF.md) |
| 美术任务单、案例与验证记录 | [完整任务单目录](complex_ui/README.md) |
| 运行、操作与测试 | [游戏 README](../../game/README.md) |

## 机制与设计

| 文件 | 用途 |
| --- | --- |
| [厚墙突破原型](mechanics/THICK_WALL_PROTOTYPE.md) | 新局撞墙、阶段记录、穿墙、存档兼容与验证范围 |
| [飞船对接与扩容](mechanics/SHIP_DOCKING.md) | 对接、耐久、容量、超载与存档说明 |
| [生产科技](mechanics/PRODUCTION_TECH.md) | 十级采集与作物增产规则 |
| [2026-10-26 修改记录](mechanics/MECHANICS_UPDATE_2026-10-26.md) | 当时的需求对应与验证记录；历史数值不作为当前配置 |
| [早期军队与超级岛需求](mechanics/FUTURE_FEATURES.md) | 已废止的历史战斗需求与预算，不再作为开发目标 |
| [机制梳理目录](design/MECHANICS_INDEX.md) | 历史逐项设计与修改流程 |
| [农田地块 UI](design/12-农田地块UI.md) | 地块信息、交互与表现设计 |

## 归档约定

- `complex_ui/`：任务单、提示词模板、案例和验收记录。绘制代码与导出脚本在 `game/art_templates/complex_ui/`；案例中的同名脚本从该目录查找。
- `mechanics/`：游戏机制说明与历史修改记录。文中 `scripts/`、`tests/` 等路径以 `game/` 为根。
- `design/`：设计提案与可填写审阅表。表格上的“已明确”是需求状态，不代表已经实现。
- 历史任务单保留原内容，不把旧版本效果或数值自动当成当前要求；用户最新确认优先。
- 根目录 `AGENTS.md` 保留自动发现入口；根目录和游戏 `README.md` 保留启动入口。授权文件、素材随包说明与候选清单继续随原资源保存。
- HTML 意见填写后点击“保存已填写 HTML”，将意见写进下载文件；浏览器草稿不等于已经保存到磁盘。

本目录于 2026-11-04 从项目根目录、游戏机制文档、美术任务单及本地设计目录集中整理。整理只调整文件位置与引用，不代表重新审核历史内容。
