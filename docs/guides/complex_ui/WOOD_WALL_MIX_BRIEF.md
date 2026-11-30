# 十二张原木墙块混排预览

- 用户要求：组合已生成的十二张 UI，看一整块大墙的效果；使用 Ponytail full。
- 素材：`wood_variants_a/a1…a6.png` 与 `wood_variants_aged_v1/a1…a6.png`，只读。
- 排列：4 列 × 3 行，原版与旧化版交错，各用一次；具体映射保存在 `artifacts/wall-world-preview/wood-mix-12-layout.json`。
- 范围：仅拼接已有素材，内部行不重复显示底部木材端面，端面只显示在最下外沿。不修改图内装饰，不重新生成纹样，不改游戏。
- 预览：`artifacts/wall-world-preview/wood_mix_12.gd` 通过 Godot 独立视口绘制，输出 `wood-mix-12.png`。
- 检查：十二张唯一素材均出现一次；比例一致，原图未覆盖。绳索衔接和接缝仍按当前素材展示，未假定无缝。
- 状态：供用户判断，尚未采用。
