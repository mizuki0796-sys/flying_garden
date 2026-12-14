# 五种墙块素材与连接接入说明

更新：2026-11-10。当前整理入口，取代 2026-11-09 对接文档中的“下一步”与素材状态；旧文档保留为历史。

本次完成整理、索引和打包，没有修改游戏玩法或替换运行时素材。合金连接已获用户“好”的反馈；其余以各材质最新任务单和下列效果为参考，不把整理授权扩大为游戏实装。

## 素材与层序

素材根目录：`asset-library/01_islands_sky/flying_garden_wall_tiles_v1/`。
预览根目录：`artifacts/wall-world-preview/`。机器可读清单见素材根目录 `integration_catalog.json`，包含每张尺寸、透明通道、SHA-256、顶面与底侧面源矩形、布局、倍率及连接入口。

| 内→外 | 素材编号 / 稳定键 | 当前单块素材 | 当前整墙效果 | 厚度 / 血量 |
| --- | --- | --- | --- | --- |
| 1 | 4 / wood | wood_variants_a/a1—6 + wood_variants_aged_v1/a1—6，共12张 | wood-joined-v2.png | 5格 / 3H |
| 2 | 1 / rubble | rubble_variants_aged_v1/a1—6，共6张 | stone-mix-wall-unified.png | 4格 / 5H |
| 3 | 2 / concrete | concrete_variants_green_v1/a1—6，共6张 | concrete-joined-v2.png | 3格 / 7H |
| 4 | 5 / reinforced | reinforced_concrete_aged_v1/a1—6-fine-rejected.png，共6张 | reinforced-continuous-wall.png | 2格 / 9H |
| 5 | 3 / alloy | alloy_rust_variants_v1/a1—6，共6张 | alloy-joined.png | 1格 / 11H |

共36张当前单块，另保留5张基础母版。`fine-rejected` 是早先风格试验的文件名，后来明确用该组查看偏写实整墙，现保留原名及哈希追溯；不能误认为存在另一组已完成的粗像素 a1—6。合金 a1—6 表示锈蚀递增，不表示耐久损伤或等级。碎石 `*-sparse`、混凝土未加苔版和 `*-raw` 等保留在溯源目录，不是当前默认选择。

世界内到外编号 4→1→2→5→3，厚度5/4/3/2/1，总厚15；内径20000格，半径边界10000/10005/10009/10012/10014/10015。H为初级普通地块单块血量，仅存倍数。圆环格心距离区间左闭右开。这些是后续接入配置，当前 `thick_wall.gd` 仍是另一套厚墙玩法原型，不能直接套用新数值。

## 已有连接实现

所有源矩形为原图像素 `(x,y,width,height)`；遮罩坐标属于各自完整预览画布，不能当作80×64游戏格坐标。绘制顺序为原块顶面→外沿底侧面→限定区域补绘→必要色板处理。逻辑格约80×64，预览倍率不是最终游戏倍率；应先实测单块锚点与像素密度，不能按整张透明PNG尺寸拉伸到格子。

| 材质 | 复现入口（预览目录内） | 连接规则和保护项 |
| --- | --- | --- |
| 原木 | wood_mix_12.gd → wood_join_v2.gd | 4×3固定布局；两条横接缝 BANDS，排除绳结花菇等 GUARDS；32px重叠区选阶梯切口，不模糊；只最下排显示端面 |
| 碎石 | stone_mix.gd → stone_palette_preview.gd | 3×2固定布局；两竖一横 BANDS；先叠 stone-mix-patch，再用 stone_palette.gdshader 统一石色，保护青苔与 GEMS；色板遮罩不能直接套别的布局 |
| 混凝土 | concrete_green_wall.gd → concrete_join_v2.gd | 3×2固定布局；SPANS 按完整砌块范围补绘，不把高光截成窄条；保留绿色植物、DETAILS裂纹磨损；前一步会重新写出绿色单块，只在包副本运行 |
| 整体水泥 | reinforced_realistic_wall.gd（六块排列参考） | 连续效果为另行生成的整幅图；不存在可重放的局部接缝图层，也未保证六块内部像素不变。不能从整墙概念图直接切出无缝地块 |
| 合金 | alloy_rust_wall.gd → alloy_join.gd | 3×2固定布局；17px竖缝与15px横缝局部覆盖；保留模块板件与锈斑；仅闭合空隙和整理接合线，仍有机械分件边界。成品额外裁去标注，patch/mask仍是1383×800画布 |

连接脚本中的坐标、保护区、选缝函数为权威来源；清单不重复维护复杂 SPANS/GUARDS。补绘层、遮罩、原始生成结果、提示词、验证JSON随包保留。所有现有连接补绘仅验证指定布局，不是通用自动拼接素材。

## 后续游戏连接算法与接入位置

复用 `game/scripts/island_tiles.gd::_draw_textured_ground` 的邻接遍历与 `pixel_terrain.gd::draw_original/draw_join/draw_cliff_join` 的层次；它们当前只识别地形材质，不能把 wall 键直接传进去。包中这两个文件位于 `reference-code/`，仅供对照，不可覆盖游戏当前实现。

1. 每格保存稳定材质键与变体编号；锈蚀不自动关联HP。使用固定世界种子/格坐标选变体，不能每帧随机；明确存档兼容后再加入新字段。
2. 用四方向占用表判断外露边。邻格为空才显示外轮廓与底侧面；不同材质相邻是材质交界，不画成悬空断面，也不跨材质涂抹锈斑/青苔。
3. 同材质接缝仅遍历右、下邻居，各画一次。竖缝对应左右相邻，横缝对应上下相邻。接缝遇到外沿时缩进，保护原轮廓；拐角、T形和四格交点另验。
4. 目前固定补绘不能依序贴到随机墙上。先为实际相邻变体组合制作局部连接素材，或明确采用固定宏块重复方案，再映射到本地坐标；不可通过拉伸整张预览mask适配。原木绳索、石材矿点、混凝土植物、合金铆钉都需作为保护对象。
5. 第四层整体水泥需先确定可平铺基础面和破损叠层，再做边缘/角连接；当前连续效果只作美术参考。禁止冒充已经有通用连接逻辑。
6. 墙体绘制从 `thick_wall.gd::draw_world` 接入时，保留碰撞、推进、保存及地图行为，另行明确与新世界圆环的关系。大量墙格按可见区域/区块生成和缓存，不能预创建完整20000格内径圆环的全部节点。

运行时用最近邻过滤、统一锚点及父级缩放，不随意镜像带光照和装饰的素材。当前部分素材偏写实，最终80×64逻辑尺寸下的辨识度和像素密度尚需实测。不要为“统一规范”重画用户已确认的效果。

## 使用归档

归档保留原相对路径，入口 `README.md` 与 `index.html` 可直接打开。`game/project.godot` 是仅用于预览的最小工程，不是游戏工程；本次新建于交接包内。代码参考位于 `reference-code/`。

安装Godot后，在解压目录执行（需要图形渲染，不能用headless截图）：

```powershell
godot --path game --script res://../artifacts/wall-world-preview/wood_join_v2.gd --rendering-method gl_compatibility --audio-driver Dummy
godot --path game --script res://../artifacts/wall-world-preview/stone_palette_preview.gd --rendering-method gl_compatibility --audio-driver Dummy
godot --path game --script res://../artifacts/wall-world-preview/concrete_join_v2.gd --rendering-method gl_compatibility --audio-driver Dummy
godot --path game --script res://../artifacts/wall-world-preview/alloy_join.gd --rendering-method gl_compatibility --audio-driver Dummy
```

这四条直接消费包内已保存的中间产物。要重做全部流程，按上表从左往右执行；水泥连续图没有确定性重生成脚本，保留PNG与提示词即可审阅。

构建命令：`python artifacts/handoffs/build_wall_integration_package.py`，依赖当前环境Pillow，仅检查PNG不改图。目标已存在时停止，避免覆盖旧归档。包内MANIFEST保存文件大小及哈希，外部verification保存ZIP校验结果。既有预览验证JSON是对应制作阶段证据；本次重新验证的是目录完整性、源图一致性和归档内容。

## 接入验收

- 先验证孤立块、横/竖相邻、2×2交点、L/T形、缺口、不同材质边界及底面遮挡；接缝外原图不变。
- 在真实80×64逻辑尺寸及整数缩放下检查锈蚀差异、花菇/青苔辨识、像素密度和接缝闪烁。
- 打破一格后只更新该格及受影响邻接；保存重载后变体和破损保持一致；碰撞图与可见墙面一致。
- 最后检查可视区裁剪、区块边界接缝及帧时间。以上游戏内验收尚未执行，本次不声称可直接投产。
