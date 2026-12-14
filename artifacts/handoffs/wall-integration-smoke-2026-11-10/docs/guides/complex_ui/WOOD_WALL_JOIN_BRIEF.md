# 原木墙连接候选

## V2：按上下木纹局部补绘（当前）

- 后续反馈：用户回复“ok，我们再搞一下第二种墙块，石头”，认可当前原木候选效果并转入碎石墙工作；未因此自动接入游戏。

- 最新反馈：上一版接口像直接焊接，生硬。V1 不采用。
- 使用内置 ImageGen，以原始 wood-mix-12.png 为编辑母版，补绘两条内部横向接缝。保留生成原始结果 wood-joined-v2-raw.png 与完整提示词 wood-joined-v2-prompt.txt。
- 允许区域：屏幕坐标 (66,310,1392,115)、(66,552,1392,112)，扣除脚本 GUARDS 中的装饰保护区；原始十二张 PNG 不改。
- 合成：wood_join_v2.gd 先调用原有 Wall 绘制，再在上述范围内叠加透明补绘层。上下边界在 32 像素重叠区域内选取颜色差较小的阶梯路径，不透明度混合、不模糊。生成图仅做局部补绘，不全图采用。
- 输出：[效果图](../../../artifacts/wall-world-preview/wood-joined-v2.png)、[接缝细节](../../../artifacts/wall-world-preview/wood-joined-v2-detail.png)、[左原图右新版](../../../artifacts/wall-world-preview/wood-joined-v2-comparison.png)。透明补绘层、遮罩、验证 JSON 均为 wood-joined-v2-*。
- 验证：215754 个变化像素；遮罩外变化 0，指定装饰保护区变化 0；十二张母版 SHA-256 与 V1 记录一致。渲染已检查，横向整排断口减弱。
- 限制：此补绘仅对应当前 4×3 排列，未制作任意邻接组合的连接素材；绳索仍保持原有高度和终止方式。未接入游戏，等待审阅。

## V1：内部纹理覆盖（历史，用户未接受）

- 用户要求：像已有地块一样优化原木墙拼接，先查看效果图。
- 母版：wood_variants_a 与 wood_variants_aged_v1 的十二张 a1—a6；保持只读，哈希随验证记录保存。
- 布局、镜头、比例：沿用 wood_mix_12.gd 的 4×3、0.3 倍与裁切坐标。
- 允许变化：内部共享边缘；用原图内部木纹遮住重复的顶部亮边和底部暗带，逐根木材错开拼接位置。
- 必须保持：外轮廓、底部端面、木结、绳索、花菇及旧化。接缝附近的装饰保护区从覆盖范围中扣除，保持原始绘制。
- 实现：wood_wall_join_preview.gd 继承现有混排绘制；采用 PixelTerrain.draw_join 的原图纹理窄带覆盖方法，不重画母版，不模糊或改色。
- 验证：同视口渲染前后画面，逐像素检查允许接缝以外完全一致，检查装饰保护区完全一致，输出遮罩与哈希。
- 状态：候选效果图，尚未采用，未接入游戏；绳索不同高度的终止方式保留原版，本轮不增添统一横绳。
- 本次验收：131288 个像素变化；接缝范围外变化 0，装饰保护区变化 0。图像已渲染查看；原先整排顶部亮边明显减弱，局部木纹过渡及绳索断头仍可见，不宣称任意排列无缝。
- 输出：[候选效果](../../../artifacts/wall-world-preview/wood-joined-candidate.png)、[左原版右候选](../../../artifacts/wall-world-preview/wood-joined-before-after.png)、[验证记录](../../../artifacts/wall-world-preview/wood-joined-verification.json)。
