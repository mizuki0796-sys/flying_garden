# 混凝土浅苔青芽整墙

- 用户要求：青苔多一点；用这些元素生成一面墙，Ponytail full。
- 六张母版 concrete_variants_v1/a1—a6 只读；先提取前轮 ImageGen 生成的绿色植物像素叠回母版，保存到 concrete_variants_green_v1。
- 布局：上排 a1/a4/a2，下排 a5/a3/a6，3×2。源顶面 (166,155,1070,790)，倍率 0.4；底侧面只画在最下排。
- 允许变化：新增浅色青苔沿灰缝及砌块边缘蔓延、内部共享边框局部衔接；原小青芽保留。
- 不变区：原有非植物砌块表面、缺角、磨损、细纹、配色、外轮廓与标注。补绘只提取新增绿色与指定共享缝区域，保存遮罩逐像素验证。
- 预览采用 Godot 实际混排绘制与补绘图层，保存母版、生成原始图、提示词和验证记录。仍为待审候选，不接入游戏。

## 当前 V2：接口与高光修正

- 用户追加：拼接优化，高光有些地方不好，接口仍别扭。
- 改为按共享接头所在的完整砌块范围补绘，去掉内部重复 L 形亮边与面板边框；局部范围见 concrete_join_v2.gd 的 SPANS。保留正常灰缝与左上受光。
- 原浅苔与青芽的绿色像素保留；裂纹和磨损保护区见 DETAILS。补绘仅在登记范围中显示。
- [当前效果](../../../artifacts/wall-world-preview/concrete-joined-v2.png)、[原始生成结果](../../../artifacts/wall-world-preview/concrete-joined-v2-raw.png)、[完整提示词](../../../artifacts/wall-world-preview/concrete-joined-v2-prompt.txt)、[验证](../../../artifacts/wall-world-preview/concrete-joined-v2-verification.json)。使用内置 ImageGen。
- 验证：478277 个像素变化，遮罩外变化 0；预览已渲染检查。当前仅针对该 3×2 排列，未完成通用相邻组合适配或游戏实装。
